#!/bin/bash
# Makes the installable files in dist/:  bash build.sh
cd "$(dirname "$0")" || exit 1
exec > >(tee build.log) 2>&1
command -v flutter >/dev/null || export PATH="$HOME/flutter/bin:$PATH"
mkdir -p dist

echo "== Android"
if flutter build apk --release; then
  cp build/app/outputs/flutter-apk/app-release.apk dist/Arrows.apk
else echo "ANDROID FAILED"; fi

echo "== macOS"
if flutter build macos --release; then
  T=$(mktemp -d) && cp -R build/macos/Build/Products/Release/arrows.app "$T/Arrows.app" && ln -s /Applications "$T/Applications" &&
    hdiutil create -volname Arrows -srcfolder "$T" -ov -format UDZO dist/Arrows.dmg
else echo "MACOS FAILED"; fi

echo "== Done"; ls -lh dist
