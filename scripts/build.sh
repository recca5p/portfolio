#!/usr/bin/env bash
# build.sh: runs the Astro production build (npm run build), then asserts
# dist/index.html or dist/en/index.html exists and counts the HTML pages
# and total dist size in KB. Fails if the build or the assertion fails.
set -euo pipefail
cd "$(dirname "$0")/.."

tmp_log=$(mktemp)
trap 'rm -f "$tmp_log"' EXIT

failed=0
code=0
npm run build >"$tmp_log" 2>&1 || code=$?
cat "$tmp_log"
if [ "$code" -ne 0 ]; then
  failed=1
fi

pages=0
dist_kb=0
if [ -d dist ]; then
  pages=$(find dist -type f -name '*.html' | wc -l | tr -d ' ')
  dist_kb=$(du -sk dist | cut -f1)
fi

if [ ! -f dist/index.html ] && [ ! -f dist/en/index.html ]; then
  echo "FAIL: neither dist/index.html nor dist/en/index.html exists after build"
  failed=1
fi

echo "RESULT build: pages=$pages dist_kb=$dist_kb"
exit "$failed"