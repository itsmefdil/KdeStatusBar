#!/usr/bin/env bash
# Install, then restart plasmashell with the QML module on its import path.
source "$(dirname "$0")/common.sh"
"$PROJECT_DIR/scripts/install.sh"
# The env script only runs at login; set the variable in the systemd user session too,
# so the restarted plasmashell finds the module right away.
systemctl --user set-environment QML_IMPORT_PATH="$QML_DIR${QML_IMPORT_PATH:+:$QML_IMPORT_PATH}"
if systemctl --user is-active --quiet plasma-plasmashell.service; then
    systemctl --user restart plasma-plasmashell.service
else
    kquitapp6 plasmashell || true
    (QML_IMPORT_PATH="$QML_DIR" kstart plasmashell >/dev/null 2>&1 &)
fi
echo "plasmashell restarted"
