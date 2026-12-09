#!/usr/bin/env bash
# json.sh: checks that every .json file outside node_modules/, dist/, and
# .astro/ parses, by running scripts/check-json.py with python3 (falling
# back to python). Fails if no Python interpreter is found or any JSON
# file fails to parse.
set -euo pipefail
cd "$(dirname "$0")/.."

python_bin=""
if command -v python3 >/dev/null 2>&1; then
  python_bin=python3
elif command -v python >/dev/null 2>&1; then
  python_bin=python
fi

if [ -z "$python_bin" ]; then
  echo "FAIL: neither python3 nor python found on PATH"
  echo "RESULT json: json=0"
  exit 1
fi

exec "$python_bin" scripts/check-json.py