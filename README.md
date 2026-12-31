# Music Player — v1 (iOS 10.3.3, 32-bit)

A local, offline music player for iPhone 5c (iOS 10.3.3, armv7 / armv7s).

- Swift 4 language mode (`SWIFT_VERSION = 4.0`), programmatic UIKit only.
- No SwiftUI, Combine, async/await, SF Symbols or iOS 11+ APIs.
- No third-party packages. Only AVFoundation, MediaPlayer, UIKit and CoreGraphics.
- No image assets: every icon is drawn in code by `Utils/IconRenderer.swift`.
  The only Interface Builder file is `LaunchScreen.storyboard`, which is required so iOS 10
  runs the app at full screen size.

## Features

1. **Library** – scans the app's `Documents` folder on launch and on pull-to-refresh, reads
   ID3 / MP4 / RIFF metadata (`AVAsset.commonMetadata`) for title, artist, album, duration and
   artwork, and shows clean fallback values when tags are missing.
2. **File import** – `UIFileSharingEnabled` and `LSSupportsOpeningDocumentsInPlace` are set, so
   files can be copied into `Documents` with iTunes File Sharing, Finder or the Files app.
   Accepted extensions: `.mp3`, `.m4a`, `.wav`, `.flac` (case-insensitive, sub-folders included).
3. **Playback engine** – `Services/AudioPlayerManager.swift` (singleton) wraps `AVAudioPlayer`
   with the `AVAudioSessionCategoryPlayback` category so audio keeps playing when the screen
   locks or the app goes to the background. Supports play, pause, next, previous, seek,
   shuffle and repeat Off / All / One, plus audio interruption handling (calls, Siri, alarms).
4. **Lock Screen and Control Center** – `MPRemoteCommandCenter` (play, pause, toggle, next,
   previous, change playback position) and `MPNowPlayingInfoCenter` (title, artist, album,
   artwork, elapsed time, duration, playback rate).
5. **UI** – dark, modern layout:
   - `LibraryViewController`: search bar (local filter on title / artist / album), table of
     songs with artwork, title, artist and duration, pull-to-refresh, empty-state message.
   - `MiniPlayerView`: blurred (`UIBlurEffect(style: .dark)`) bar pinned above the bottom edge
     with artwork, title, artist, play/pause button and a thin progress bar. Tap to open the
     full player.
   - `NowPlayingViewController`: modal sheet with large artwork and shadow, title, artist,
     seek slider with elapsed / remaining time, shuffle, previous, play/pause, next and repeat.

## Project structure

```
MusicPlayer.xcodeproj/            Xcode project (shared scheme: MusicPlayer)
MusicPlayer/
  AppDelegate.swift               App entry point, navigation controller, dark nav bar
  Info.plist                      Background audio, file sharing, launch screen, portrait only
  LaunchScreen.storyboard         Plain dark launch screen (no code, no assets)
  Models/
    Song.swift                    Track model: metadata, artwork cache, time formatting
  Services/
    LibraryScanner.swift          Documents scan + AVAsset metadata extraction
    AudioPlayerManager.swift      AVAudioPlayer, queue, shuffle/repeat, Now Playing, remote commands
  Utils/
    IconRenderer.swift            All playback icons drawn with UIBezierPath / CoreGraphics
    Theme.swift                   Shared dark-theme colors
  Views/
    MiniPlayerView.swift          Blurred floating mini-player
    SongCell.swift                Library row cell
  Controllers/
    LibraryViewController.swift   Library screen
    NowPlayingViewController.swift  Full Now Playing sheet
```

The code is split so v2 features can be added without touching playback logic: playlists can
wrap `AudioPlayerManager.play(_:startingAt:)`, and an equalizer or lyrics screen can observe
the player notifications (`playerTrackDidChange`, `playerStateDidChange`,
`playerProgressDidChange`, `playerModeDidChange`) and read `Song` / `currentTime`.

## Build settings already configured

| Setting | Value |
| --- | --- |
| `IPHONEOS_DEPLOYMENT_TARGET` | `10.3` |
| `ARCHS[sdk=iphoneos*]` | `armv7 armv7s` |
| `VALID_ARCHS[sdk=iphoneos*]` | `armv7 armv7s` |
| `ONLY_ACTIVE_ARCH` | `YES` (Debug), `NO` (Release, so the archive is a fat armv7 + armv7s binary) |
| `SWIFT_VERSION` | `4.0` |
| `TARGETED_DEVICE_FAMILY` | `1` (iPhone) |
| `ENABLE_BITCODE` | `NO` |
| `SUPPORTED_PLATFORMS` | `iphoneos iphonesimulator` |

The architecture override applies to device builds only. Simulator builds keep the default
architecture, so you can still preview the UI in a simulator if your Xcode has an iOS 10.3
simulator runtime.

## Requirements on the Mac

- **Xcode 13.4** (recommended) or Xcode 12.5.1. Xcode 13.4 is the last release that can build
  for `armv7` / `armv7s` with a deployment target of iOS 10.3 and debug a device running
  iOS 10.3.3. Xcode 14 and later cannot build for 32-bit devices.
- Xcode 9.x is the option if you want the original Swift 4.0 compiler; the project file
  (`objectVersion 46`) opens in it. Xcode 13.4 still accepts `SWIFT_VERSION = 4.0`; if your
  Xcode version rejects `4.0`, set **Swift Language Version** to **Swift 4.2** – the code uses
  no Swift-4.2-only APIs.
- A Mac with a Lightning cable, your Apple ID added in **Xcode > Preferences > Accounts**, an
  iPhone 5c on iOS 10.3.3, and a unique bundle identifier (the project uses
  `com.example.musicplayer`; change it to something you own).

## 1. Build and run directly on the iPhone 5c (easiest)

1. Open `MusicPlayer.xcodeproj` in Xcode.
2. Select the **MusicPlayer** target > **General** (or **Signing & Capabilities**).
   - Set **Bundle Identifier** to a unique value, for example `com.yourname.musicplayer`.
   - Enable **Automatically manage signing** and choose your **Team**.
   - Confirm **Deployment Target** is `10.3` and, under **Build Settings > Architectures**,
     that **Architectures** shows `armv7 armv7s` (for the device SDK). Under **Swift Compiler -
     Language**, **Swift Language Version** must be `Swift 4` (or `4.2`).
3. Connect the iPhone 5c, unlock it and tap **Trust** on the computer prompt.
4. Pick the device in the Xcode toolbar scheme selector and press **Run** (⌘R).
5. On the iPhone: **Settings > General > Device Management** (iOS 10 wording: **Profiles &
   Device Management**), select your Apple ID and tap **Trust**. Free personal teams expire
   after 7 days; repeat Run to reinstall.

## 2. Build a signed `.ipa` from the command line

Replace `YOURTEAMID` with your 10-character Apple Team ID (find it at
<https://developer.apple.com/account> or in Xcode > Preferences > Accounts).

```bash
# Archive (Release: armv7 + armv7s fat binary)
xcodebuild -project MusicPlayer.xcodeproj \
           -scheme MusicPlayer \
           -configuration Release \
           -sdk iphoneos \
           -archivePath build/MusicPlayer.xcarchive \
           archive \
           DEVELOPMENT_TEAM=YOURTEAMID
```

### Option A – export the `.ipa` with Xcode

Create `ExportOptions.plist`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>method</key>
    <string>development</string>
    <key>teamID</key>
    <string>YOURTEAMID</string>
    <key>compileBitcode</key>
    <false/>
    <key>stripSwiftSymbols</key>
    <false/>
</dict>
</plist>
```

Then export:

```bash
xcodebuild -exportArchive \
           -archivePath build/MusicPlayer.xcarchive \
           -exportOptionsPlist ExportOptions.plist \
           -exportPath build/export
# result: build/export/MusicPlayer.ipa
```

Use `<string>ad-hoc</string>` instead of `development` if you have a paid developer account
and registered device UDIDs. In the Xcode GUI the same flow is **Product > Archive >
Distribute App > Development / Ad Hoc**.

### Option B – package the archived `.app` into an IPA manually

Use this when you need an unsigned or re-signable IPA (for example for a sideloading tool):

```bash
rm -rf build/Payload build/MusicPlayer.ipa
mkdir -p build/Payload
cp -R build/MusicPlayer.xcarchive/Products/Applications/MusicPlayer.app build/Payload/
(cd build/Payload && zip -ry ../MusicPlayer.ipa Payload)
# result: build/MusicPlayer.ipa
```

For a completely unsigned archive (no Apple ID needed at build time), add
`CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY=""` to the `xcodebuild
archive` command above, then sign the packaged IPA with your own certificate later.

### Verify the binary before installing

```bash
lipo -info build/MusicPlayer.xcarchive/Products/Applications/MusicPlayer.app/MusicPlayer
# expected: Architectures in the fat file: ... are: armv7 armv7s

otool -l build/MusicPlayer.xcarchive/Products/Applications/MusicPlayer.app/MusicPlayer | grep -A3 LC_VERSION_MIN_IPHONEOS
# expected: version 10.3
```

If `lipo` shows only one architecture, the archive was built with `ONLY_ACTIVE_ARCH = YES`;
make sure you archived the **Release** configuration.

## 3. Install the `.ipa` on iOS 10.3.3

- **Signed with your own development certificate** (Option A or a manually signed IPA):
  install with the Xcode **Devices and Simulators** window (drag the `.ipa` or use the
  “+” button), Apple Configurator 2, or a sideloading tool that supports iOS 10, such as
  Sideloadly. Free-account builds stop working after 7 days.
- **Ad hoc / enterprise signed**: install with Apple Configurator 2, an MDM, or a sideloading
  tool, as with any signed IPA for a registered device.
- **Unsigned IPA on a jailbroken iOS 10.3.3 device** (optional): re-sign the `.app` (for
  example with `ldid -S` and an entitlements file that contains `get-task-allow` and
  `application-identifier`) and install it with AppSync/Filza. This is not required for the
  normal Xcode flow above.

## 4. Add music to the app

- On iOS 10, use **iTunes**: connect the iPhone, open the device, go to **Apps**, scroll to
  **File Sharing**, pick **Music Player**, and use **Add…** to copy `.mp3`, `.m4a`, `.wav` or
  `.flac` files into **Music Player Documents**.
- On macOS 10.15 or later, Finder shows the app's Files location for file-sharing apps.
- `LSSupportsOpeningDocumentsInPlace` also lets the Files app open the app's `Documents`
  folder on iOS 11 and later (it is ignored on iOS 10, as required for iOS 10 compatibility).
- Reopen the app or pull the library down to rescan.

### Playback format note

iOS 10 AVFoundation plays MP3, M4A (AAC and ALAC) and WAV. It cannot decode FLAC (FLAC
playback arrived in iOS 11). FLAC files are still scanned and listed with fallback metadata,
and the app shows a “Cannot Play” alert if you try to play one on iOS 10.3.3.

## What is not included in v1

- No app icon asset catalog: the app installs and runs, but the home screen shows a blank
  icon. Add an `AppIcon` set in an asset catalog later if you need one.
- No persisted playback state, playlists, equalizer or lyrics; those are the planned v2
  extensions. `Song`, the scanner and the player notifications are structured to support them.
- No App Store packaging: the App Store no longer accepts 32-bit-only apps. Use one of the
  installation methods above.
