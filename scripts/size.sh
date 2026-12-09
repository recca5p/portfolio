#!/usr/bin/env bash
# size.sh: fails if dist/ totals more than 20 MB, if any single file in
# public/ is larger than 3 MB, or if public/cv/Tan-Phat-Vo-CV.pdf is
# missing. Builds dist/ first if it is missing so the sizes are real.
set -euo pipefail
cd "$(dirname "$0")/.."

failed=0

if [ ! -d dist ]; then
  build_code=0
  bash scripts/build.sh || build_code=$?
  if [ "$build_code" -ne 0 ]; then
    failed=1
  fi
fi

if [ ! -f public/cv/Tan-Phat-Vo-CV.pdf ]; then
  echo "FAIL: public/cv/Tan-Phat-Vo-CV.pdf is missing"
  failed=1
fi

dist_kb=0
if [ -d dist ]; then
  dist_kb=$(du -sk dist | cut -f1)
fi
# 20 MB budget, in KiB as reported by du -k.
if [ "$dist_kb" -gt 20480 ]; then
  echo "FAIL: dist/ is ${dist_kb}KB, over the 20480KB (20MB) budget"
  failed=1
fi

max_public_kb=0
if [ -d public ]; then
  while IFS= read -r file; do
    kb=$(du -k "$file" | cut -f1)
    case "$kb" in
      ''|*[!0-9]*) continue ;;
    esac
    if [ "$kb" -gt "$max_public_kb" ]; then
      max_public_kb=$kb
    fi
    # 3 MB budget per public file, in KiB as reported by du -k.
    if [ "$kb" -gt 3072 ]; then
      echo "FAIL: $file is ${kb}KB, over the 3072KB (3MB) per-file budget"
      failed=1
    fi
  done < <(find public -type f -print)
else
  echo "FAIL: public/ directory is missing"
  failed=1
fi

echo "RESULT size: dist_kb=$dist_kb max_public_kb=$max_public_kb"
exit "$failed"