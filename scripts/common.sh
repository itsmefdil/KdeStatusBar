#!/usr/bin/env bash
# Shared helpers. Sourced by the other scripts.
set -euo pipefail
PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PACKAGE_DIR="$PROJECT_DIR/package"
PLUGIN_ID="$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1]))["KPlugin"]["Id"])' "$PACKAGE_DIR/metadata.json")"
PLUGIN_VERSION="$(python3 -c 'import json,sys;print(json.load(open(sys.argv[1]))["KPlugin"]["Version"])' "$PACKAGE_DIR/metadata.json")"
BUILD_DIR="$PROJECT_DIR/build"
QML_DIR="$HOME/.local/lib/qml"
ENV_SCRIPT="$HOME/.config/plasma-workspace/env/kdestatusbar.sh"
