#!/usr/bin/env bash
# smoke.sh: builds dist/ first if it is missing, then runs the Node smoke
# server/checker in scripts/smoke.mjs (see that file for what it asserts).
set -euo pipefail
cd "$(dirname "$0")/.."

if [ ! -f dist/en/index.html ]; then
  build_code=0
  bash scripts/build.sh || build_code=$?
  if [ "$build_code" -ne 0 ]; then
    echo "FAIL: prerequisite build failed, cannot smoke test"
    echo "RESULT smoke: urls=0 ok=0"
    exit 1
  fi
fi

exec node scripts/smoke.mjs