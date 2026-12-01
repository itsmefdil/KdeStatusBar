#!/usr/bin/env bash
# User install, no sudo:
#   C++ module  -> ~/.local/lib/qml/io/github/itsmefdil/statusbar
#   env script  -> ~/.config/plasma-workspace/env/kdestatusbar.sh (adds that dir to QML_IMPORT_PATH at login)
#   plasmoid    -> ~/.local/share/plasma/plasmoids
source "$(dirname "$0")/common.sh"
"$PROJECT_DIR/scripts/build.sh" >/dev/null
cmake --install "$BUILD_DIR" | grep -v "Up-to-date" || true

mkdir -p "$(dirname "$ENV_SCRIPT")"
cat > "$ENV_SCRIPT" <<'ENV'
# Added by KdeStatusBar: lets plasmashell find the io.github.itsmefdil.statusbar QML module.
case ":${QML_IMPORT_PATH:-}:" in
    *":$HOME/.local/lib/qml:"*) ;;
    *) export QML_IMPORT_PATH="$HOME/.local/lib/qml${QML_IMPORT_PATH:+:$QML_IMPORT_PATH}" ;;
esac
ENV

if kpackagetool6 -t Plasma/Applet --show "$PLUGIN_ID" >/dev/null 2>&1; then
    kpackagetool6 -t Plasma/Applet --upgrade "$PACKAGE_DIR"
else
    kpackagetool6 -t Plasma/Applet --install "$PACKAGE_DIR"
fi
echo "Installed $PLUGIN_ID $PLUGIN_VERSION"
