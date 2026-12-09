#!/usr/bin/env bash
# verify.sh: runs each check target as a separate `make <target>`
# invocation, in order, keeping going after failures. The full output of
# each target is written to .verify/<target>.log. At the end it prints
# only a short table: target | exit code | key numbers | HEAD SHA, where
# key numbers are the text after "RESULT <target>:" in that target's log
# and HEAD SHA is `git rev-parse --short=12 HEAD` plus a +dirty suffix
# when the tree has uncommitted changes other than .verify/. Exits
# non-zero if any target failed. Override the target list with
# VERIFY_TARGETS="lint test"; set VERIFY_E2E=1 to also run e2e.
set -euo pipefail
cd "$(dirname "$0")/.."

mkdir -p .verify

targets="${VERIFY_TARGETS:-lint build test smoke secrets size json}"
if [ "${VERIFY_E2E:-}" = "1" ]; then
  case " $targets " in
    *" e2e "*) ;;
    *) targets="$targets e2e" ;;
  esac
fi

sha=$(git rev-parse --short=12 HEAD 2>/dev/null || echo unknown)
dirty=""
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  status_output=$(git status --porcelain --untracked-files=normal 2>/dev/null || true)
  if printf '%s\n' "$status_output" | grep -v -F '.verify/' | grep -q .; then
    dirty="+dirty"
  fi
fi
full_sha="${sha}${dirty}"

failed=0
total=0
rows=""
for target in $targets; do
  total=$((total + 1))
  log=".verify/$target.log"
  code=0
  make "$target" >"$log" 2>&1 || code=$?
  key_numbers=""
  if [ -f "$log" ]; then
    result_line=$(grep "^RESULT $target:" "$log" | tail -n 1 || true)
    if [ -n "$result_line" ]; then
      key_numbers=$(printf '%s' "$result_line" | sed "s/^RESULT $target: //")
    fi
  fi
  if [ -z "$key_numbers" ]; then
    key_numbers="-"
  fi
  if [ "$code" -ne 0 ]; then
    failed=$((failed + 1))
  fi
  rows="${rows}${target} | ${code} | ${key_numbers} | ${full_sha}
"
done

printf '%s' "$rows"
echo "RESULT verify: targets=$total failed=$failed"
if [ "$failed" -ne 0 ]; then
  exit 1
fi
exit 0