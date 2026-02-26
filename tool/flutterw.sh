#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
ROOT_DIR="$(cd "$APP_DIR/../.." && pwd)"

export HOME="$ROOT_DIR"
export PUB_CACHE="$ROOT_DIR/.pub-cache-local"

exec "$ROOT_DIR/.tooling/flutter/bin/flutter" "$@"
