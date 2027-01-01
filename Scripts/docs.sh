#!/bin/bash
# Makes the README's pictures: the real popup and settings window, with invented
# windows, over a plain backdrop that hides everything else on the screen region.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build docs/images
sources=()
while IFS= read -r file; do sources+=("$file"); done < <(find Kit Sources -name '*.swift' ! -name App.swift | sort)
xcrun swiftc -swift-version 5 -D DEBUG -parse-as-library -target "$(uname -m)-apple-macos26.0" \
    "${sources[@]}" Scripts/Documentation.swift -o build/docs
# Inside a copy of the app it finds the icon and the version.
./build.sh --dev >/dev/null
rm -rf build/Docs.app
cp -R "build/BetterPreview Dev.app" build/Docs.app
mv build/docs build/Docs.app/Contents/MacOS/BetterPreview
build/Docs.app/Contents/MacOS/BetterPreview docs/images
rm -rf build/Docs.app
