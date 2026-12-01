#!/usr/bin/env bash
# C++ unit tests + qmllint over the plasmoid.
source "$(dirname "$0")/common.sh"
"$PROJECT_DIR/scripts/build.sh" >/dev/null
cmake --install "$BUILD_DIR" >/dev/null   # qmllint reads the installed module
ctest --test-dir "$BUILD_DIR" --output-on-failure
QMLLINT="$(command -v qmllint6 || command -v qmllint || echo /usr/lib/qt6/bin/qmllint)"
find "$PACKAGE_DIR" -name '*.qml' -print0 | xargs -0 "$QMLLINT" -I "$QML_DIR" --unqualified disable --import disable >/dev/null \
    && echo "qmllint: ok"
