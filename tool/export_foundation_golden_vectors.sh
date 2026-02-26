#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FLUTTER_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
RUNTIME_DIR="/tmp/foundation_vector_runtime"
export npm_config_cache="/tmp/foundation_vector_runtime_npm_cache"

mkdir -p "$RUNTIME_DIR"
if [ ! -f "$RUNTIME_DIR/package.json" ]; then
  npm --prefix "$RUNTIME_DIR" init -y >/dev/null 2>&1
fi

if [ ! -x "$RUNTIME_DIR/node_modules/.bin/tsx" ]; then
  npm --prefix "$RUNTIME_DIR" install --silent tsx >/dev/null
fi

"$RUNTIME_DIR/node_modules/.bin/tsx" "$FLUTTER_ROOT/tool/export_foundation_golden_vectors.ts"
node "$FLUTTER_ROOT/tool/sync_foundation_replay_from_vectors.mjs"
