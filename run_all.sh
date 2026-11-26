#!/usr/bin/env bash
# Full experiment. Usage:  ./run_all.sh [database] [scale]      e.g.  ./run_all.sh perf_lab 1
# Needs: PostgreSQL 14+, psql on PATH, python3 + psycopg2 (pip install -r requirements.txt)
set -euo pipefail
DB="${1:-perf_lab}"; SCALE="${2:-1}"
export DATABASE_URL="${DATABASE_URL:-dbname=$DB}"
PSQL="psql -d $DB -v ON_ERROR_STOP=1"

createdb "$DB" 2>/dev/null || echo "database $DB already exists - reusing it"
$PSQL -f sql/00_setup_schema.sql
$PSQL -v scale="$SCALE" -f sql/01_generate_data.sql      # a minute or two at scale 1

echo "=== BEFORE: no indexes (can take several minutes) ==="
python3 benchmark.py baseline
python3 benchmark.py explain baseline

echo "=== Creating indexes ==="
$PSQL -f sql/03_create_indexes.sql

echo "=== AFTER: indexes + rewrites + hints ==="
python3 benchmark.py optimized
python3 benchmark.py explain optimized
python3 benchmark.py report
