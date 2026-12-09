#!/usr/bin/env python3
"""check-json.py: parses every .json file in the repo outside
node_modules/, dist/, .astro/, .git/, and .verify/, reporting any file
that does not parse. Prints a final RESULT json line with the number of
files that parsed and exits non-zero on any failure (or if no JSON files
were found at all).
"""
import json
import os
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SKIP_DIRS = {"node_modules", "dist", ".astro", ".git", ".verify"}


def main():
    parsed = 0
    total = 0
    failures = []
    for dirpath, dirnames, filenames in os.walk(ROOT):
        dirnames[:] = sorted(d for d in dirnames if d not in SKIP_DIRS)
        for name in sorted(filenames):
            if not name.endswith(".json"):
                continue
            total += 1
            path = Path(dirpath) / name
            try:
                with path.open(encoding="utf-8") as handle:
                    json.load(handle)
                parsed += 1
            except Exception as error:  # noqa: BLE001 - report any parse error
                rel = path.relative_to(ROOT)
                failures.append(f"{rel}: {error}")
    for failure in failures:
        print(f"FAIL: {failure}")
    if total == 0:
        print("FAIL: no .json files found outside node_modules/, dist/, and .astro/")
    print(f"RESULT json: json={parsed}")
    return 1 if failures or total == 0 else 0


if __name__ == "__main__":
    sys.exit(main())