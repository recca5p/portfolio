#!/usr/bin/env bash
# e2e.sh: optional browser end-to-end check. Runs the Playwright review in
# scripts/verify-review.mjs when a Chromium/Chrome browser is available
# (building dist/ first if needed). When no browser is available it
# prints a SKIPPED result and exits 0 if ALLOW_NO_BROWSER=1, otherwise
# it fails. Not part of `make verify` unless VERIFY_E2E=1.
set -euo pipefail
cd "$(dirname "$0")/.."

tmp_log=$(mktemp)
trap 'rm -f "$tmp_log"' EXIT

browser=""
if [ -x /usr/bin/google-chrome-stable ]; then
  browser=/usr/bin/google-chrome-stable
else
  for candidate in google-chrome-stable google-chrome chromium chromium-browser; do
    if command -v "$candidate" >/dev/null 2>&1; then
      browser=$(command -v "$candidate")
      break
    fi
  done
fi

if [ -z "$browser" ]; then
  if [ "${ALLOW_NO_BROWSER:-}" = "1" ]; then
    echo "SKIPPED: no chromium browser found"
    echo "RESULT e2e: SKIPPED browser=none"
    exit 0
  fi
  echo "FAIL: no chromium browser found; install one or set ALLOW_NO_BROWSER=1 to skip"
  echo "RESULT e2e: browser=none"
  exit 1
fi

if [ ! -f dist/en/index.html ]; then
  build_code=0
  bash scripts/build.sh >"$tmp_log" 2>&1 || build_code=$?
  cat "$tmp_log"
  if [ "$build_code" -ne 0 ]; then
    echo "FAIL: prerequisite build failed, cannot run browser review"
    echo "RESULT e2e: browser=fail"
    exit 1
  fi
fi

code=0
node scripts/verify-review.mjs >"$tmp_log" 2>&1 || code=$?
cat "$tmp_log"
if [ "$code" -ne 0 ]; then
  echo "RESULT e2e: browser=fail"
  exit 1
fi

echo "RESULT e2e: browser=ok"
exit 0