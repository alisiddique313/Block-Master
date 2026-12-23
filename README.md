# Block Master

An offline-first Flutter block puzzle for Android and iOS.

## Features
- Classic 8×8 block puzzle with a wider 1–5 cell piece set, direct touch dragging, and tap-to-place controls.
- Score, personal best, line clears, combo multipliers, and blast effects.
- Adventure mode with 30 distinct layouts, Ruby/Sapphire/Obsidian objectives, and saved unlocks.
- Pause, resume, restart, audio settings, and offline local progress.
- Haptic feedback plus optional music, sound effects, and voice callouts.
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
