#!/usr/bin/env bash
# test.sh: this repo has no unit test runner, so the test suite is the
# build-output checks: SEO validation, CSP hash check, and html-validate.
# Runs npm run seo:check, npm run csp:check, and npm run html:check against
# dist/ (building first if dist/ is missing) and counts validation units:
# seo pages + csp inline scripts + html-validate files. A run that collects
# 0 tests, or any failing sub-check, fails.
set -euo pipefail
cd "$(dirname "$0")/.."

tmp_log=$(mktemp)
trap 'rm -f "$tmp_log"' EXIT

if [ ! -d dist ]; then
  build_code=0
  bash scripts/build.sh >"$tmp_log" 2>&1 || build_code=$?
  cat "$tmp_log"
  if [ "$build_code" -ne 0 ]; then
    echo "FAIL: prerequisite build failed, collected 0 tests"
    echo "RESULT test: tests=0 failed=1 seo=0 csp=0 html=0"
    exit 1
  fi
fi

failed=0
seo=0
csp=0
html=0

code=0
npm run seo:check >"$tmp_log" 2>&1 || code=$?
cat "$tmp_log"
if [ "$code" -eq 0 ]; then
  seo=$(sed -n 's/.*SEO validation passed for \([0-9][0-9]*\) canonical pages.*/\1/p' "$tmp_log" | head -n 1)
  if [ -z "$seo" ]; then
    seo=0
    failed=$((failed + 1))
    echo "FAIL: seo:check passed but no page count could be parsed"
  fi
else
  failed=$((failed + 1))
fi

code=0
npm run csp:check >"$tmp_log" 2>&1 || code=$?
cat "$tmp_log"
if [ "$code" -eq 0 ]; then
  csp=$(sed -n 's/.*CSP script hashes match \([0-9][0-9]*\) inline scripts.*/\1/p' "$tmp_log" | head -n 1)
  if [ -z "$csp" ]; then
    csp=0
    failed=$((failed + 1))
    echo "FAIL: csp:check passed but no script count could be parsed"
  fi
else
  failed=$((failed + 1))
fi

# html-validate is invoked by the html:check npm script with a fixed list
# of dist/*.html files; count that list in package.json (6 files).
html_expected=$(grep -o 'dist/[^ "]*\.html' package.json | wc -l | tr -d ' ')
code=0
npm run html:check >"$tmp_log" 2>&1 || code=$?
cat "$tmp_log"
if [ "$code" -eq 0 ]; then
  html=$html_expected
else
  failed=$((failed + 1))
fi

tests=$((seo + csp + html))
if [ "$tests" -eq 0 ]; then
  echo "FAIL: test collected 0 tests (seo=$seo csp=$csp html=$html); refusing to pass an empty suite"
  if [ "$failed" -eq 0 ]; then
    failed=1
  fi
fi

echo "RESULT test: tests=$tests failed=$failed seo=$seo csp=$csp html=$html"
if [ "$failed" -ne 0 ]; then
  exit 1
fi
exit 0