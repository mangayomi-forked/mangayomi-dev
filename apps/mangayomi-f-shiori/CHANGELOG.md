# Changelog

All notable changes to this project are documented here, in the format from
[Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

## Unreleased

## Version 1.0.0

### [2027-01-01]

#### Added

- Sync between your devices, with or without a computer: one device can host sync and the others pair by QR code or link, or you can run the standalone sync server (a download link is on the sync screen). Sync includes auto sync, manual upload and download, and paired device management.
- Sync checks the app or server version before pairing and syncing and says which side needs an update when they differ.
- Automatic backups have their own Backups screen to restore, save a copy or delete them, and a setting chooses how many automatic backups to keep.
- Library updates can include or exclude categories, and can refresh details such as covers, titles and descriptions along with new chapters, with a setting to turn that on or off.
- Images in manga descriptions are shown, with a setting to turn them off.
- Reader additions: a vertical chapter navigator, show content in the cutout area, load ahead only on Wi-Fi, and show actions on long tap.
- A default category can be chosen for new library entries.
- Browse safeguards: hide entries already in the library, and choose allowed content warnings (Safe, Mixed, 18+) with an option to apply them to installed extensions.
- Clean up tools in Data and storage: clear cookies, clear WebView data, reindex downloads, and reset a title's reader settings.

#### Changed

- The old account-based sync (email login) is removed; sync now runs between your own devices or through the sync server you run.
- Extension server updates now prompt on launch when a newer version is available, keep the server address in sync after updating, and restart a stale server on start.

#### Fixed

- Editing an extension and the video player work again with older extensions.
- The volume control plugin was updated to a fixed version.

## Version 1.0.0-beta

### [2026-12-29]

#### Added

- App update checks understand prerelease versions: a prerelease build updates to the newest stable release when one is newer, otherwise to the newest prerelease, while a stable build installs only newer stable releases automatically and shows a prerelease notice on a manual check.

#### Changed

- Extension server updates are limited to versions this app release is known to work with, so an incompatible engine is never offered.
- Extensions that need newer Mihon source fields now load again.
- Underlying app libraries were updated to current versions.

#### Fixed

- After updating the extension server, the app stops the older running server and starts the installed one, so the update takes effect without restarting the app.

## Version 1.0.0-alpha.3

### [2026-12-29]

#### Fixed

- The source browser keeps its own grid size, separate from the library, so changing it inside an extension no longer changes the library grid.

## Version 1.0.0-alpha.2

### [2026-12-29]

#### Added

- The source browser has a Grid size control on phones and TV, so the number of tiles per row can be changed without opening the library settings.

#### Changed

- The app shows itself as Mangayomi F Shiori on the device.
- The Android app icon's circle is smaller, matching Mangayomi F.
- The video player sets itself up through the current platform playback interface, keeping filters, subtitles and episode controls working as before.
- Bundled Go and Rust components were updated to fix known security issues.
- Android debug builds for a device now compile only that device's architecture, making local builds much faster.

#### Fixed

- Refreshing the repository list after a change no longer loops, while the source refresh still happens automatically.
- Closing the add-repository dialog cleans up after it closes.
- The Security settings rows use the standard side spacing again, so their switches no longer sit against the screen edge.
- The manga reader top bar is tall enough for the title and chapter line without crowding the bottom edge.
- Cropping very large images no longer risks an arithmetic overflow in the image decoder.

## Version 1.0.0-alpha.1

### [2026-12-16]

#### Fixed

- Turning on logs no longer crashes the logger or floods the terminal with repeated errors when log lines arrive quickly.

## Version 1.0.0-alpha

### [2026-12-16]

First public release of `mangayomi-shiori`, the Shiori interface of the
Mangayomi reader and watcher. `mangayomi-shiori` shares its business core with
`mangayomi-forked`.

#### Added

- Shiori interface with violet app icon, own app name, and own version and
  update check.
- Android phone APKs, Android TV APKs, unsigned iOS IPA for sideloading, macOS
  DMG, Windows EXE and ZIP, and Linux AppImage, DEB, RPM and ZIP packages.
- Reader and watcher features from the Mangayomi core, including library,
  sources, reading and playback screens.
- Extension management through repositories the user adds; the app ships with
  no sources.

#### Installation notes

- Android builds are signed with the fork's own key. Windows and macOS builds
  are unsigned, and the iOS build is unsigned on purpose so a sideloading tool
  can sign it with the user's own Apple ID.
- Every platform installs without a store account or a paid certificate.
- Linux AppImage carries everything needed. Linux DEB and RPM packages expect
  `mpv` from the system.
- Linux DEB targets Ubuntu 24.04 and newer.
- Mihon-format extensions do not work: their Java runtime was published by an
  account that no longer exists, so there is nothing left to download. The iOS
  build also has no embedded runtime for Mihon extensions.
- Windows and macOS warn about an unknown developer on first launch. On macOS
  allow the app once in System Settings.
