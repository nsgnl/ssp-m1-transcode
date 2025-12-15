#!/usr/bin/env bash
set -euo pipefail

# This script builds the project on Linux AMD64 using CMake and Make.
# It assumes all dependencies are installed (run make setup from the m1-sdk root first).

BUILD_DIR="./build/build-linamd"
APP_TARGET="ssp-m1-transcode"
DIST_DIR="./dist/linamd"

# Check that we're on Linux AMD64
if [[ "$(uname)" != "Linux" ]]; then
  echo "This script must be run on Linux."
  exit 1
fi

ARCH="$(uname -m)"
if [[ "$ARCH" != "x86_64" && "$ARCH" != "amd64" ]]; then
  echo "This script must be run on AMD64 (x86_64) Linux."
  exit 1
fi

rm -rf "$BUILD_DIR"
cmake -S . -B "$BUILD_DIR" \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_RPATH="\$ORIGIN/../lib" \
  -DCMAKE_INSTALL_RPATH_USE_LINK_PATH=ON
cmake --build "$BUILD_DIR" --config Release --target "$APP_TARGET"
echo "Linux AMD64: $BUILD_DIR/$APP_TARGET"

mkdir -p "$DIST_DIR"
cp "$BUILD_DIR/$APP_TARGET" "$DIST_DIR/"
echo "Linux AMD64: Copied $APP_TARGET to $DIST_DIR/"