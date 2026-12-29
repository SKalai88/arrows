#!/bin/bash
# Used by GitHub Actions: makes the platform folder for one system, with its name,
# window size and icon.   bash ci.sh android|macos|windows|linux
set -e
cd "$(dirname "$0")"
flutter create --org com.example --project-name arrows --platforms "$1" .
flutter pub get
case "$1" in
  android)
    perl -pi -e 's/android:label="arrows"/android:label="Arrows"/' android/app/src/main/AndroidManifest.xml
    ;;
  macos)
    perl -pi -e 's/^(\s*)self\.setFrame\(windowFrame, display: true\)/$&\n$1self.setContentSize(NSSize(width: 500, height: 860))\n$1self.minSize = NSSize(width: 360, height: 600)\n$1self.center()/' macos/Runner/MainFlutterWindow.swift
    ;;
  windows)
    perl -pi -e 's/size\(1280, 720\)/size(500, 860)/; s/Create\(L"arrows"/Create(L"Arrows"/' windows/runner/main.cpp
    # The sound plugin still uses an older C++ feature that new Visual Studio versions reject.
    perl -pi -e 's/^(project\(.*)$/$1\nadd_compile_definitions(_SILENCE_EXPERIMENTAL_COROUTINE_DEPRECATION_WARNINGS)/' windows/CMakeLists.txt
    ;;
  linux)
    perl -pi -e 's/1280, 720/500, 860/; s/"arrows"\)/"Arrows")/ if /title/' linux/runner/my_application.cc
    ;;
esac
# The icon tool stops at a platform folder that is missing, so list only this one.
if [ "$1" != linux ]; then
  {
    echo "flutter_launcher_icons:"
    echo '  image_path: "assets/icon/icon.png"'
    echo "  android: $([ "$1" = android ] && echo true || echo false)"
    echo "  ios: false"
    echo '  adaptive_icon_background: "#ffc91f"'
    echo '  adaptive_icon_foreground: "assets/icon/foreground.png"'
    if [ "$1" = macos ]; then
      printf '  macos:\n    generate: true\n    image_path: "assets/icon/icon_mac.png"\n'
    elif [ "$1" = windows ]; then
      printf '  windows:\n    generate: true\n    image_path: "assets/icon/icon_mac.png"\n    icon_size: 256\n'
    fi
  } > icons_ci.yaml
  dart run flutter_launcher_icons -f icons_ci.yaml
fi
