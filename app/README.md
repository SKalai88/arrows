# Arrows app (Flutter)

One codebase for Android, iPhone/iPad, macOS and Windows.

1. `bash setup.sh` once: makes the platform folders and icons, then runs the checks. Output goes to `setup.log`.
   Set your own id before a store release: `ORG=com.yourcompany bash setup.sh`. It cannot change after the first upload.
2. `flutter run -d macos`, or `flutter run` with a phone connected.
3. `bash build.sh` makes `dist/Arrows.apk` and `dist/Arrows.dmg`.

- iPhone: open `ios/Runner.xcworkspace` in Xcode, choose your team under Signing, then run.
- Windows: must be built on a Windows PC with `flutter build windows`.
- The release APK uses the debug key until you add your own signing key, so it is for testing, not for Play Store.

| File | What is in it |
| --- | --- |
| `lib/levels.dart` | Level generator. `LevelSpec.of` is the difficulty curve |
| `lib/game.dart` | Rules, lives, hints |
| `lib/board.dart` | Drawing the sign and arrows |
| `lib/roads.dart` | Colour themes and scenery |
| `lib/game_screen.dart`, `lib/dialogs.dart` | Screens and buttons |
