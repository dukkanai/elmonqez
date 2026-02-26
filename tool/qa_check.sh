#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

cd "$ROOT_DIR"

node ./tool/verify_identity_isolation.mjs
node ./tool/verify_fl8_phase3_batch2.mjs
node ./tool/verify_fl8_phase3_batch3.mjs
node ./tool/verify_fl8_phase3_batch4.mjs
node ./tool/verify_fl8_phase3_batch5.mjs
node ./tool/verify_fl8_phase3_batch6.mjs
node ./tool/verify_fl8_phase3_batch7.mjs
node ./tool/audit_fl8_content.mjs
./tool/flutterw.sh analyze
./tool/flutterw.sh test

echo "QA checks passed."
