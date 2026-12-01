#!/usr/bin/env bash
# Render the README screenshots with made-up data (dev/demo/Shots.qml) into docs/screenshots/.
# Nothing personal ends up in the images: no real apps, networks, devices or media.
# Runs inside plasmawindowed through a temporary hook in the *installed* copy, restored after.
source "$(dirname "$0")/common.sh"
OUT="$PROJECT_DIR/docs/screenshots"
mkdir -p "$OUT"
"$PROJECT_DIR/scripts/install.sh" >/dev/null 2>&1
INSTALLED="$HOME/.local/share/plasma/plasmoids/$PLUGIN_ID/contents/ui/StatusBar.qml"
python3 - "$INSTALLED" "$PROJECT_DIR/dev/demo/Shots.qml" "$OUT" <<'PY'
import sys
path, shots, out = sys.argv[1:]
s = open(path).read().rstrip()
s = s[:-1] + f'''
    Loader {{ z: 999; source: "file://{shots}"; onLoaded: item.outDir = "{out}" }}
}}
'''
open(path, "w").write(s)
PY
QML_IMPORT_PATH="$QML_DIR${QML_IMPORT_PATH:+:$QML_IMPORT_PATH}" timeout 20 plasmawindowed "$PLUGIN_ID" 2>&1 \
    | grep -E "Error|error" | grep -v "kf\." || true
"$PROJECT_DIR/scripts/install.sh" >/dev/null 2>&1   # restore the clean copy
echo "Saved: $OUT/bar.png $OUT/dropdowns.png"
