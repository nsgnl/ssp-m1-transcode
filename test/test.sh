#!/bin/bash
set -euo pipefail

# Set transcode binary based on OS and architecture
OS="$(uname)"
ARCH="$(uname -m)"

# macos arm64
if [[ "$OS" == "Darwin" && "$ARCH" == "arm64" ]]; then
  TRANSODE_BIN="../dist/mac/ssp-m1-transcode"
# linux arm64
elif [[ "$OS" == "Linux" && ( "$ARCH" == "aarch64" || "$ARCH" == "arm64" ) ]]; then
  TRANSODE_BIN="../dist/linarm/ssp-m1-transcode"
# linux amd64
elif [[ "$OS" == "Linux" && ( "$ARCH" == "x86_64" || "$ARCH" == "amd64" ) ]]; then
  TRANSODE_BIN="../dist/linamd/ssp-m1-transcode"
else
  echo "Unsupported OS/Architecture: $OS / $ARCH"
  exit 1
fi

# Verify that transcode binary exists
if [[ ! -f "$TRANSODE_BIN" ]]; then
  echo "Transcode binary not found: $TRANSODE_BIN, See README.md for build instructions."
  exit 1
fi

INPUT_FILE="./m1-input.wav"
OUTPUT_FILE="./m1-output-5.1.mp4"

# Verify ffmpeg is installed
if ! command -v ffmpeg &> /dev/null; then
  echo "ffmpeg could not be found, please install ffmpeg to proceed."
  exit 1
fi

# delete output file if it exists
if [[ -f "$OUTPUT_FILE" ]]; then
  rm "$OUTPUT_FILE"
fi

# 1) Decode Mach1Spatial-8 WAV to raw float32 PCM on stdout
ffmpeg -i "$INPUT_FILE" -hide_banner \
  -vn \
  -ac 8 \
  -ar 48000 \
  -f f32le \
  -acodec pcm_f32le \
  - \
| \

# 2) Transcode M1Spatial-8 -> 7.1_M via Mach1Transcode
"$TRANSODE_BIN" \
  -in-fmt M1Spatial-8 \
  -out-fmt 5.1_C \
| \

# 3) Encode raw float32 5.1 PCM from stdin into a Dolby Digital Plus DDP 5.1 MP4 file
ffmpeg -hide_banner \
  -f lavfi -i "color=c=black:s=1920x1080:r=30" \
  -f f32le -ac 6 -ar 48000 -acodec pcm_f32le -i - \
  -map 0:v:0 -map 1:a:0 \
  -c:v libx264 -tune stillimage -pix_fmt yuv420p \
  -c:a eac3 -ac 6 -b:a 768k \
  -shortest \
  -movflags +faststart \
  -y "$OUTPUT_FILE"