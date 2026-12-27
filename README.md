# Apollo Clean (iOS)

Apple Music-inspired Flutter iOS music player with 100% compatible `apollo_backup_*.zip` (`backup.json`) import/export.

## Features
- **Apple Music-style UI**: Frosted-glass bottom navigation (`Home`, `Library`, `Search`), floating `MiniPlayer`, and full-screen `NowPlayingSheet` with blurred artwork backdrop.
- **Reliable playback**: Resolves audio streams via `youtube_explode_dart` (preferring MP4/AAC for iOS `AVPlayer`) and plays via `just_audio` + `audio_service` + `audio_session` with automatic stream-URL retry and lock-screen controls.
- **Apollo Backup Restore & Export**: Import your existing `apollo_backup_*.zip` (or raw `backup.json`) directly in **Library → Restore Backup**, and export backups back in the same format.

## Building an `.ipa`
1. **Cloud (no Mac Xcode/Flutter needed)**: Push this folder to a GitHub repo; `.github/workflows/ios-ipa.yml` builds `ApolloClean.ipa` (unsigned, ready for TrollStore / Sideloadly / AltStore).
2. **Local Mac (with Flutter + Xcode + CocoaPods installed)**:
   ```bash
   flutter create --platforms=ios --org com.apolloclean --project-name apollo_music_clean .
   # restore ios/Runner/Info.plist and ios/Podfile if overwritten, then:
   flutter pub get
   flutter build ios --release --no-codesign
   ```
