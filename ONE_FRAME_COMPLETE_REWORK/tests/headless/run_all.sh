#!/usr/bin/env bash
# From project root:  LUAU=/path/to/luau tests/headless/run_all.sh
set -e
LUAU=${LUAU:-luau}
python3 tests/headless/build_bundle.py
for t in tests/headless/*_tests.luau; do echo "== $t"; $LUAU "$t"; done
