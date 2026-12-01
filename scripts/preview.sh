#!/usr/bin/env bash
# Run the widget in its own window next to the real panel. The built-in tray keeps
# running: several StatusNotifierHosts are allowed, so icons simply show in both.
source "$(dirname "$0")/common.sh"
"$PROJECT_DIR/scripts/install.sh" >/dev/null
export QML_IMPORT_PATH="$QML_DIR${QML_IMPORT_PATH:+:$QML_IMPORT_PATH}"
exec plasmawindowed "$PLUGIN_ID" "$@"
