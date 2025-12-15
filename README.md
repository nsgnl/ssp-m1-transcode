# Mach1Transcode & Mach1Decode Real-Time Audio Player

experiments by `no.signal.labs`

## Introduction

This is a minimum **REAL-TIME** transcoding commandline example that operates on stdin and stdout.

## Development

### Prepare

-   Requirements: `m1-sdk` (deep clone repo to fetch all dependencies)
-   Clone this repo in `m1-sdk/examples/mach1-spatial-c/commandline/`
-   Run `make setup` command from the `m1-sdk` root.
    ⚠️ use ubuntu to build linux versions!

### Build

Use the build script for your os:

-   macos (m1/arm): `bash ./build-mac.sh`
-   linux (amd64): `bash ./build-linamd.sh`
-   linux (arm64): `bash ./build-linarm.sh`

## Usage

Install required dependencies. The install script installs them for your OS automatically (using apt on linux or bash on macos)

```bash
bash ./dist/install.sh
```

Try the example command from the `./test` folder.

```bash
cd ./test
bash ./test/sh
```

This reads the `m1-input.wav` file to stdin using ffmpeg, transcodes it using ssp-m1-transcode, then writes out a transcoded file using ffmpeg.

## notes:

-   20251215 building on linux-amd (ubuntu):
    needed to install `build-essential`, `software-properties-common` & `git` before running `make setup` in the root `m1-sdk`

    ```bash
    sudo apt update
    sudo apt-get -y install build-essential software-properties-common
    ```

-   20251215 building on linux-arm (debian):
    many errors, not supported with root makefile, so better just use ubuntu
