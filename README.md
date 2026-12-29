<p align="center"><img src="docs/images/icon.png" width="120" alt="Arrows app icon: a yellow road sign with a turning arrow"></p>
<h1 align="center">Arrows</h1>
<p align="center">A tap puzzle game on a road sign. Send every arrow off the board without a crash.</p>
<p align="center"><b>This whole app was built with <a href="https://claude.com">Claude</a> in less than 1 hour</b>,<br>from the first message to a working Android app.</p>
<p align="center"><a href="https://skalai88.github.io/arrows/"><b>Play in your browser</b></a> · <a href="https://github.com/SKalai88/arrows/releases/latest"><b>All downloads</b></a></p>

![Five levels, one from each road: desert, coast, forest, roadworks and night](docs/images/screens.png)

## Download

| System | File | How to install |
| --- | --- | --- |
| Android | [Arrows-Android.apk](https://github.com/SKalai88/arrows/releases/latest/download/Arrows-Android.apk) | Open the file and allow installs from this source |
| Windows | [Arrows-Windows-Setup.exe](https://github.com/SKalai88/arrows/releases/latest/download/Arrows-Windows-Setup.exe) | Run it. If SmartScreen appears: More info, then Run anyway |
| Mac | [Arrows-Mac.dmg](https://github.com/SKalai88/arrows/releases/latest/download/Arrows-Mac.dmg) | Drag Arrows to Applications. If macOS blocks it: System Settings, Privacy & Security, Open Anyway |
| Linux (x64) | [Arrows-Linux.tar.gz](https://github.com/SKalai88/arrows/releases/latest/download/Arrows-Linux.tar.gz) | Extract, then run `./arrows`. Needs GTK 3 and GStreamer |
| iPhone, iPad | [Play in the browser](https://skalai88.github.io/arrows/) | Apple allows installs only through the App Store. In Safari: Share, then Add to Home Screen |

The warnings appear because the apps are not signed with a paid developer certificate yet.

## How to play

<img src="docs/images/play.gif" width="260" align="right" alt="A level being cleared, arrow by arrow">

- Tap an arrow. If its lane is clear, it drives off the sign.
- If another arrow is in the way, it crashes and you lose one of three lives.
- Hold an arrow to see its lane first. Slide away to cancel.
- Clear the sign to win. No crashes earns three stars.
- Stuck? There are three hints on every level.

On a computer you can also use the arrow keys and Enter, H for a hint and R to restart.

**What is inside**

- Endless levels that get harder up to level 46, then stay at that size
- Every level can be solved: the first 300 are checked by an automatic test
- Five roads, and a shaped board such as a heart or a diamond every fifth level
- Works offline, with no ads and no account

<br clear="right">

## Build it yourself

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.38 or newer. On a Mac:

```bash
cd app
bash setup.sh            # makes the platform folders and icons, runs the tests
flutter run -d macos     # or: flutter run, with a phone connected
```

To make all the downloads again: Actions, Build downloads, Run workflow.

| Folder | What is in it |
| --- | --- |
| `app/` | The Flutter app. `lib/levels.dart` is the level generator |
| `docs/` | The browser version, in plain JavaScript, and the pictures on this page |

The pictures show the browser version, which has the same design and the same levels. The Overpass typeface is used under the SIL Open Font License.
