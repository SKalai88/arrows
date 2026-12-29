#!/bin/bash
# Run once on your Mac:  bash setup.sh
# Uses your own bundle id if you set one:  ORG=com.yourcompany bash setup.sh
cd "$(dirname "$0")" || exit 1
exec > >(tee setup.log) 2>&1
ORG="${ORG:-com.example}"
fail() { echo; echo "SETUP FAILED: $1"; exit 1; }

command -v flutter >/dev/null || export PATH="$HOME/flutter/bin:$PATH"
command -v flutter >/dev/null || fail "flutter not found"
flutter --version

echo; echo "== Platform folders ($ORG.arrows)"
flutter create --org "$ORG" --project-name arrows --platforms android,ios,macos,windows . || fail "flutter create"

# App name under the icon, and a tall window on desktop.
sed -i '' 's/android:label="arrows"/android:label="Arrows"/' android/app/src/main/AndroidManifest.xml
W=macos/Runner/MainFlutterWindow.swift
grep -q setContentSize "$W" || sed -i '' 's/^\( *\)self.setFrame(windowFrame, display: true)/&\
\1self.setContentSize(NSSize(width: 500, height: 860))\
\1self.minSize = NSSize(width: 360, height: 600)\
\1self.center()/' "$W"
sed -i '' 's/size(1280, 720)/size(500, 860)/; s/Create(L"arrows"/Create(L"Arrows"/' windows/runner/main.cpp

echo; echo "== Packages and icons"
flutter pub get || fail "pub get"
dart run flutter_launcher_icons || fail "icons"

echo; echo "== Checks"
flutter analyze --no-fatal-infos --no-fatal-warnings || fail "analyze"
flutter test || fail "tests"
flutter devices
echo; echo "SETUP OK. Try it:  flutter run -d macos"
