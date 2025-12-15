#!/usr/bin/env bash
set -euo pipefail

OS_NAME="$(uname)"
ARCH_NAME="$(uname -m)"

# Installs the required dependencies for the project based on the operating system.
if [[ "$OS_NAME" == "Darwin" ]]; then
  echo "Installing dependencies for macOS..."
  # Install dependencies using Homebrew
    if ! command -v brew &> /dev/null; then
        echo "Homebrew not found. Please install Homebrew first."
        exit 1
    fi
    brew update
    brew install rtaudio libsndfile
    echo "macOS architecture: $ARCH_NAME"
elif [[ "$OS_NAME" == "Linux" ]]; then
  echo "Installing dependencies for Linux..."
  # Install dependencies using apt-get
    if ! command -v apt-get &> /dev/null; then
        echo "apt-get not found. Please use a compatible package manager."
        exit 1
    fi
    sudo apt-get update
    sudo apt-get install -y librtaudio-dev libsndfile1-dev
    echo "Linux architecture: $ARCH_NAME"
else
  echo "Unsupported operating system: $OS_NAME"
  exit 1
fi

echo "Dependencies installed successfully."