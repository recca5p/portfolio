#!/usr/bin/env bash
# lint.sh: runs ESLint (npm run lint), Prettier (npm run format:check), and
# Astro typecheck (npm run typecheck). Parses the astro check summary for
# its error/warning counts. Fails if any of the three commands fails.
set -euo pipefail
cd "$(dirname "$0")/.."

tmp_log=$(mktemp)
trap 'rm -f "$tmp_log"' EXIT

failed=0
eslint_status=fail
prettier_status=fail
errors=0
warnings=0

code=0
npm run lint >"$tmp_log" 2>&1 || code=$?
cat "$tmp_log"
if [ "$code" -eq 0 ]; then
  eslint_status=ok
else
  failed=1
fi

code=0
npm run format:check >"$tmp_log" 2>&1 || code=$?
cat "$tmp_log"
if [ "$code" -eq 0 ]; then
  prettier_status=ok
else
  failed=1
fi

code=0
npm run typecheck >"$tmp_log" 2>&1 || code=$?
cat "$tmp_log"
errors=$(sed -n 's/.*- \([0-9][0-9]*\) error.*/\1/p' "$tmp_log" | head -n 1)
warnings=$(sed -n 's/.*- \([0-9][0-9]*\) warning.*/\1/p' "$tmp_log" | head -n 1)
if [ -z "$errors" ]; then
  errors=0
fi
if [ -z "$warnings" ]; then
  warnings=0
fi
if [ "$code" -ne 0 ]; then
  failed=1
  if [ "$errors" -eq 0 ]; then
    errors=1
  fi
fi

echo "RESULT lint: eslint=$eslint_status prettier=$prettier_status astro_check errors=$errors warnings=$warnings"
exit "$failed"