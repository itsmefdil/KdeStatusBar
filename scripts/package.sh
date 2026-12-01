#!/usr/bin/env bash
# Build release files into build/:
#   KdeStatusBar-<version>.tar.gz   source (C++ module + widget), what users build and install
#   KdeStatusBar-<version>.plasmoid the QML widget only; needs the C++ module installed
source "$(dirname "$0")/common.sh"
mkdir -p "$BUILD_DIR"
NAME="KdeStatusBar-$PLUGIN_VERSION"

PLASMOID="$BUILD_DIR/$NAME.plasmoid"
rm -f "$PLASMOID"
(cd "$PACKAGE_DIR" && zip -qr "$PLASMOID" . -x '*.qmlc' '*.jsc')

TARBALL="$BUILD_DIR/$NAME.tar.gz"
tar -C "$(dirname "$PROJECT_DIR")" --transform "s|^$(basename "$PROJECT_DIR")|$NAME|" \
    --exclude="$(basename "$PROJECT_DIR")/build" --exclude="$(basename "$PROJECT_DIR")/.git" \
    -czf "$TARBALL" "$(basename "$PROJECT_DIR")"

echo "$TARBALL"
echo "$PLASMOID"
