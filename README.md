# Block Master

An offline-first Flutter block puzzle for Android and iOS.

## Features
- 8×8 block puzzle with drag-and-drop and tap-to-place controls.
- Score, personal best, line clears and combo bonuses.
- Daily score challenge.
- Local top-10 leaderboard stored on device.
- Pause, resume and restart.
- Dark/light themes, haptic feedback and toggleable click feedback.
- GitHub Actions CI for formatting, analysis, tests, Android APK and unsigned iOS build.
- GitHub Release workflow publishes an Android APK after app changes reach main.

## Run
Install Flutter stable, then run flutter pub get and flutter run.

## Build notes
Android APK is produced by GitHub Actions as the Block-Master-Android artifact.
 iOS compilation runs on macOS without code signing. App Store distribution needs Apple signing credentials and an Apple Developer account.

## Leaderboard
The leaderboard is local to each device. A global cross-device leaderboard needs a trusted backend and is not claimed as implemented.

## License
MIT
