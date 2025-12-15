#!/usr/bin/env bash
set -euo pipefail

# This script builds the project on Linux ARM using CMake and Make.
# It assumes all dependencies are installed (run make setup from the m1-sdk root first).

BUILD_DIR="./build/build-linarm"
APP_TARGET="ssp-m1-transcode"
DIST_DIR="./dist/linarm"

# Check that we're on Linux ARM
if [[ "$(uname)" != "Linux" ]]; then
  echo "This script must be run on Linux."
  exit 1
fi

ARCH="$(uname -m)"
if [[ "$ARCH" != "aarch64" && "$ARCH" != "arm64" ]]; then
  echo "This script must be run on ARM64 (aarch64) Linux."
  exit 1
fi

rm -rf "$BUILD_DIR"
cmake -S . -B "$BUILD_DIR" \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_RPATH="\$ORIGIN/../lib" \
  -DCMAKE_INSTALL_RPATH_USE_LINK_PATH=ON
cmake --build "$BUILD_DIR" --config Release --target "$APP_TARGET"
echo "Linux ARM: $BUILD_DIR/$APP_TARGET"

mkdir -p "$DIST_DIR"
cp "$BUILD_DIR/$APP_TARGET" "$DIST_DIR/"
echo "Linux ARM: Copied $APP_TARGET to $DIST_DIR/"