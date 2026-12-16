# Changelog

All notable changes to this project are documented here, in the format from
[Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

## Unreleased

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
