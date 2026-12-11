#!/usr/bin/env bash
# Match the runtime's qs import alias using Qt's implicit working-directory import.
set -euo pipefail
PLUGIN_DIR=$(cd "$(dirname "$0")/.." && pwd)
: "${OMARCHY_PATH:=/usr/share/omarchy}"
export PATH="/usr/lib/qt6/bin:$PATH"
imports=$(mktemp -d)
trap 'unlink "$imports/qs"; rmdir "$imports"' EXIT
ln -s "$OMARCHY_PATH/shell" "$imports/qs"
cd "$imports"
qmllint -W 0 -I "$OMARCHY_PATH/shell" "$PLUGIN_DIR"/*.qml
