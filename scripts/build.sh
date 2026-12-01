#!/usr/bin/env bash
# Configure and build the C++ QML module (and tests) into ./build.
source "$(dirname "$0")/common.sh"
cmake -S "$PROJECT_DIR" -B "$BUILD_DIR" -DCMAKE_BUILD_TYPE=RelWithDebInfo \
    -DCMAKE_INSTALL_PREFIX="$HOME/.local" -DKDE_INSTALL_QMLDIR=lib/qml >/dev/null
cmake --build "$BUILD_DIR" -j"$(nproc)"
