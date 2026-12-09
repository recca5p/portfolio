#!/usr/bin/env bash
# secrets.sh: runs gitleaks over the working tree (gitleaks dir . with
# redacted output) and reports the finding count. Fails if gitleaks is
# missing (unless ALLOW_NO_GITLEAKS=1, which prints a SKIPPED result and
# exits 0) or if it reports any findings.
set -euo pipefail
cd "$(dirname "$0")/.."

tmp_log=$(mktemp)
trap 'rm -f "$tmp_log"' EXIT

gitleaks_bin=""
if command -v gitleaks >/dev/null 2>&1; then
  gitleaks_bin=$(command -v gitleaks)
elif [ -n "${HOME:-}" ] && [ -x "$HOME/.local/bin/gitleaks" ]; then
  gitleaks_bin="$HOME/.local/bin/gitleaks"
fi

if [ -z "$gitleaks_bin" ]; then
  if [ "${ALLOW_NO_GITLEAKS:-}" = "1" ]; then
    echo "SKIPPED: gitleaks not found on PATH or at \$HOME/.local/bin/gitleaks"
    echo "RESULT secrets: SKIPPED findings=0"
    exit 0
  fi
  echo "FAIL: gitleaks not found on PATH or at \$HOME/.local/bin/gitleaks; install gitleaks or set ALLOW_NO_GITLEAKS=1 to skip"
  echo "RESULT secrets: findings=0"
  exit 1
fi

code=0
"$gitleaks_bin" dir . --no-banner --redact --no-color >"$tmp_log" 2>&1 || code=$?
cat "$tmp_log"

findings=$(sed -n 's/.*leaks found: \([0-9][0-9]*\).*/\1/p' "$tmp_log" | head -n 1)
if [ -z "$findings" ]; then
  if [ "$code" -eq 0 ]; then
    findings=0
  else
    findings=1
  fi
fi

echo "RESULT secrets: findings=$findings"
if [ "$code" -ne 0 ] || [ "$findings" -ne 0 ]; then
  exit 1
fi
exit 0