#!/usr/bin/env python3
"""Measure the three queries before and after tuning and build the before/after table.

  python benchmark.py baseline            # run queries/q*_baseline.sql   (before indexes)
  python benchmark.py optimized           # run queries/q*_optimized.sql  (after indexes + hints)
  python benchmark.py explain optimized   # save EXPLAIN (ANALYZE, BUFFERS) plans to results/
  python benchmark.py report              # results/summary.md with speed-ups

Connection:  DATABASE_URL (default "dbname=perf_lab"), e.g.  "dbname=perf_lab user=postgres"
Options:     --runs 3 (repeat each query, median is reported)   --timeout 600 (seconds per query)
"""
import argparse
import csv
import hashlib
import os
import pathlib
import statistics
import sys
import time

ROOT = pathlib.Path(__file__).resolve().parent
QUERIES = ROOT / "queries"
RESULTS = ROOT / "results"
CSV_PATH = RESULTS / "timings.csv"
FIELDS = ["phase", "query", "run", "seconds", "rows", "checksum", "status"]
NAMES = {
    1: "Q1 - last order & spend per customer (correlated subqueries)",
    2: "Q2 - March sales by category (3-table join)",
    3: "Q3 - products not sold recently (NOT IN)",
}


def connect(timeout_s):
    import psycopg2
    conn = psycopg2.connect(os.environ.get("DATABASE_URL", "dbname=perf_lab"))
    conn.autocommit = True
    cur = conn.cursor()
    cur.execute("SET statement_timeout = %s", (int(timeout_s * 1000),))
    hints = False
    try:
        cur.execute("LOAD 'pg_hint_plan'")
        hints = True
    except psycopg2.Error as exc:
        print("note: pg_hint_plan could not be loaded (" + str(exc).splitlines()[0] + ");")
        print("      hints are ignored, only the indexes/rewrites are measured.")
    return conn, cur, hints


def load_rows():
    if not CSV_PATH.exists():
        return []
    with open(CSV_PATH, newline="", encoding="utf-8") as fh:
        return list(csv.DictReader(fh))


def save_rows(rows):
    RESULTS.mkdir(exist_ok=True)
    with open(CSV_PATH, "w", newline="", encoding="utf-8") as fh:
        writer = csv.DictWriter(fh, fieldnames=FIELDS)
        writer.writeheader()
        writer.writerows(rows)


def run_phase(phase, runs, timeout_s):
    import psycopg2
    conn, cur, hints = connect(timeout_s)
    print(f"phase={phase}  runs={runs}  timeout={timeout_s}s  pg_hint_plan={'on' if hints else 'off'}")
    new_rows = []
    for q in (1, 2, 3):
        sql_text = (QUERIES / f"q{q}_{phase}.sql").read_text(encoding="utf-8")
        for run in range(1, runs + 1):
            start = time.perf_counter()
            try:
                cur.execute(sql_text)
                data = cur.fetchall()
            except psycopg2.errors.QueryCanceled:
                new_rows.append(dict(phase=phase, query=q, run=run, seconds=timeout_s,
                                     rows="", checksum="", status="timeout"))
                print(f"  {NAMES[q]}  run {run}: TIMEOUT (> {timeout_s}s)")
                break
            secs = time.perf_counter() - start
            checksum = hashlib.md5(repr(sorted(map(repr, data))).encode()).hexdigest()[:10]
            new_rows.append(dict(phase=phase, query=q, run=run, seconds=round(secs, 3),
                                 rows=len(data), checksum=checksum, status="ok"))
            print(f"  {NAMES[q]}  run {run}: {secs:8.3f} s  rows={len(data)}  checksum={checksum}")
    conn.close()
    kept = [r for r in load_rows() if r["phase"] != phase]
    save_rows(kept + new_rows)
    print(f"saved {CSV_PATH}")


def with_explain(sql_text):
    """Insert EXPLAIN after a leading /*+ hint */ block (pg_hint_plan needs the hint first)."""
    head = ""
    body = sql_text
    if sql_text.lstrip().startswith("/*+"):
        end = sql_text.index("*/") + 2
        head, body = sql_text[:end], sql_text[end:]
    return head + " EXPLAIN (ANALYZE, BUFFERS) " + body


def explain(phase, timeout_s):
    conn, cur, hints = connect(timeout_s)
    if hints:
        cur.execute("SET pg_hint_plan.debug_print = on")
        cur.execute("SET client_min_messages = log")
    RESULTS.mkdir(exist_ok=True)
    for q in (1, 2, 3):
        sql_text = (QUERIES / f"q{q}_{phase}.sql").read_text(encoding="utf-8")
        del conn.notices[:]
        cur.execute(with_explain(sql_text))
        plan = "\n".join(row[0] for row in cur.fetchall())
        notes = "".join(conn.notices)
        out = RESULTS / f"plan_{phase}_q{q}.txt"
        out.write_text(plan + ("\n\n-- pg_hint_plan messages --\n" + notes if notes else "") + "\n",
                       encoding="utf-8")
        print("wrote", out)
    conn.close()


def build_report():
    rows = [r for r in load_rows()]
    if not rows:
        sys.exit("no timings yet - run 'baseline' and 'optimized' first")

    def stats(phase, q):
        mine = [r for r in rows if r["phase"] == phase and int(r["query"]) == q]
        ok = [float(r["seconds"]) for r in mine if r["status"] == "ok"]
        if any(r["status"] == "timeout" for r in mine):
            return None, True, {r["checksum"] for r in mine if r["checksum"]}
        return (statistics.median(ok) if ok else None), False, {r["checksum"] for r in mine}

    lines = ["| Query | Before (median s) | After (median s) | Speed-up | Same result? |",
             "|---|---|---|---|---|"]
    for q in (1, 2, 3):
        before, b_to, b_sum = stats("baseline", q)
        after, a_to, a_sum = stats("optimized", q)
        b_txt = "timeout" if b_to else ("n/a" if before is None else f"{before:.2f}")
        a_txt = "timeout" if a_to else ("n/a" if after is None else f"{after:.3f}")
        speed = f"{before / after:.0f}x" if before and after else "n/a"
        same = "yes" if b_sum and b_sum == a_sum else ("n/a" if not (b_sum and a_sum) else "NO - check!")
        lines.append(f"| {NAMES[q]} | {b_txt} | {a_txt} | {speed} | {same} |")
    text = "\n".join(lines) + "\n"
    (RESULTS / "summary.md").write_text(text, encoding="utf-8")
    print(text)
    print("saved results/summary.md")


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("command", choices=["baseline", "optimized", "explain", "report"])
    ap.add_argument("phase", nargs="?", choices=["baseline", "optimized"], help="for 'explain'")
    ap.add_argument("--runs", type=int, default=3)
    ap.add_argument("--timeout", type=float, default=600)
    args = ap.parse_args()

    if args.command in ("baseline", "optimized"):
        run_phase(args.command, args.runs, args.timeout)
    elif args.command == "explain":
        if not args.phase:
            ap.error("explain needs a phase: baseline or optimized")
        explain(args.phase, args.timeout)
    else:
        build_report()


if __name__ == "__main__":
    main()
