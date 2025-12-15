#!/usr/bin/env bash
set -euo pipefail

# This script builds the project on macOS using CMake and Make.
# It assumes that all necessary dependencies are already installed (run make setup from the m1-sdk root first).

# Define build directory
BUILD_DIR="./build/build-mac"
APP_TARGET="ssp-m1-transcode"
DIST_DIR="./dist/mac"

# check if run from macOS
if [[ "$(uname)" != "Darwin" ]]; then
  echo "This script must be run on macOS."
  exit 1
fi

rm -rf "$BUILD_DIR"
cmake -S . -B "$BUILD_DIR" \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_RPATH="@executable_path/../lib" \
  -DCMAKE_INSTALL_RPATH_USE_LINK_PATH=ON
cmake --build "$BUILD_DIR" --config Release --target "$APP_TARGET"
echo "macOS: $BUILD_DIR/$APP_TARGET"

# Copy the built application to the dist directory
mkdir -p "$DIST_DIR"
cp "$BUILD_DIR/$APP_TARGET" "$DIST_DIR/"
echo "macOS: Copied $APP_TARGET to $DIST_DIR/"