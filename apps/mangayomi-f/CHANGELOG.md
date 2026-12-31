# Changelog

All notable changes to this project are documented here, in the format from
[Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

## Unreleased

## Version 1.1.0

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
- Settings search: type a setting's name or a word from its description.
- The Discord button is back on the About screen, with the updated invite link.

#### Changed

- The old account-based sync (email login) is removed; sync now runs between your own devices or through the sync server you run.
- Extension server updates now prompt on launch when a newer version is available, keep the server address in sync after updating, and restart a stale server on start.

#### Fixed

- Editing an extension and the video player work again with older extensions.

## Version 1.1.0-alpha

### [2026-12-29]

#### Added

- App update checks understand prerelease versions: a prerelease build updates to the newest stable release when one is newer, otherwise to the newest prerelease, while a stable build installs only newer stable releases automatically and shows a prerelease notice on a manual check.

#### Changed

- Extension server updates are limited to versions this app release is known to work with, so an incompatible engine is never offered.
- Extensions that need newer Mihon source fields now load again.
- Underlying app libraries were updated to current versions.

#### Fixed

- After updating the extension server, the app stops the older running server and starts the installed one, so the update takes effect without restarting the app.

## Version 1.0.1

### [2026-12-29]

#### Fixed

- The source browser keeps its own grid size, separate from the library, so changing it inside an extension no longer changes the library grid.

## Version 1.0.0

### [2026-12-29]

#### Added

- The source browser has a Grid size control on phones and TV, so the number of tiles per row can be changed without opening the library settings.

#### Changed

- The video player sets itself up through the current platform playback interface, keeping filters, subtitles and episode controls working as before.
- Bundled Go and Rust components were updated to fix known security issues.
- Android debug builds for a device now compile only that device's architecture, making local builds much faster.

#### Fixed

- Cropping very large images no longer risks an arithmetic overflow in the image decoder.

## Version 1.0.0-rc

### [2026-12-17]

#### Changed

- The app reports itself as version 1.0.0-rc.
- Android builds use the latest stable build tools and the newer plugin build style, including the bundled volume plugin.
- Shiori uses the shared core native bridge instead of its own copy, and its add-repository dialog cleans up after it closes.

#### Fixed

- Refreshing the repository list after a change no longer loops, while the source refresh still happens automatically.
- The Security settings rows for lock delay, hiding notification content and secure screen use the standard side spacing again, so their switches no longer sit against the screen edge.
- The manga reader top bar is tall enough for the title and chapter line without crowding the bottom edge.

## Version 1.0.0-beta.1

### [2026-12-16]

#### Added

- Developer mode shows a source's code error on the source screen itself, with details to copy or fix in the code editor.

#### Fixed

- The startup error screen explains what to try, recent updates and the updates badge stay in sync with what was seen, and desktop window size and position are saved reliably.
- Restoring a backup keeps device-local settings such as updates last-seen state and library category selections.
- The source home, reader, extension and settings screens follow the shared core.

## Version 1.0.0-beta

### [2026-12-14]

#### Changed

- The app is now built in two halves, so the screens and the behaviour behind
  them can change apart from each other. Nothing looks or works differently.

## Version 1.0.0-alpha.3

### [2026-12-14]

#### Fixed

- The desktop extension server is downloaded from the project that publishes
  it, so a current Mihon extension installs and its list loads instead of the
  source failing on an engine too old for it.
- Every workflow action moved to a release that runs on the current runner
  image, so a release build no longer depends on an action that stopped
  starting.
- Linux: the AppImage carries its launcher and the tracked AppRun script, so
  the packaged app starts.
- macOS: the sound and video libraries are built at the app's minimum macOS
  version, and the volume plugin ships its privacy manifest inside the bundle.
- Android: the extension server and the platform implementations build without
  warnings, and the build tool and NDK notices are no longer written into the
  package.
- Packaging: the RPM states the licence the repository uses.

## Version 1.0.0-alpha.2

### [2026-12-12]

#### Fixed

- A source behind a Cloudflare browser check is detected from its challenge
  page, the check is solved and retried once even when the source entry does
  not claim one, and a check that cannot be solved says so and names the source
  instead of showing an empty list.
- A saved clearance is reused for later requests to the same site, including
  when a source sends its own cookie header.

## Version 1.0.0-alpha.1

### [2026-12-08]

#### Fixed

- Extension records written by a build that stored them in another order are
  read correctly, and a record can no longer be stored across a neighbouring
  column.
- No crash when updates are marked as seen.
- Browse says when a source list could not be read instead of showing nothing.
- A tracker without artwork still shows a mark.
- iOS follows the plugin's live runtime source.

## Version 1.0.0-alpha

### [2026-12-04]

The code from 0.9.9, continued. The redesign the original project had started is
not part of this branch: the old interface is kept and everything below works in
it.

#### Added

- Video filters (brightness, contrast, saturation, gamma, hue) and an audio
  delay in the player, both kept between episodes.
- VAAPI and VDPAU hardware decoding on Linux.
- Reader: configurable skipping of read, filtered and duplicate chapters, a
  warning before a missing chapter is skipped, and tall images sliced in webtoon
  mode.
- Library updates that skip completed, unread or not-started series, and that
  can download the new chapters they find.
- Downloads: continuing into the next chapters while reading, choosing which
  read chapter to delete, and pausing, resuming or moving queue entries.
- Extensions installed from another repository are offered with that repository
  named, and taken only after confirming.
- A local tracker that keeps status, progress, score and dates on the device
  with no account, with a shelf per status.
- AniList discovery: public trending and popular shelves for manga, anime and
  novels, opened from Browse.
- Choosing which browser opens external links.
- Rebinding the reader and player keys from one table.
- Locking the app only after a chosen time away.
- Keeping the window out of screenshots and the app switcher.
- The first run asking for the language first.
- Builds for Android (phone and TV), Windows, Linux and macOS, plus an unsigned
  iOS build for a sideloading tool to sign with the user's own Apple ID. None of
  them needs a store account or a paid certificate.

#### Changed

- The app has its own package id, name and icons, so it no longer looks like the
  app it was forked from.
- Trackers are named in a series' sheet, and each shelf matches entries to its
  own tracker.
- Volume, brightness, subtitle style and the episode fit are remembered.
- The badge on Updates counts what arrived since it was last opened, and each
  library reopens on the category it was left on.
- Hidden media types leave Browse, Updates, History and the tracking shelves at
  once.
- A read chapter's download can be deleted when the reader closes, sparing
  bookmarked chapters.
- Labels that arrived in English are translated, English and French.
- Settings live in a database whose columns are numbered in declaration order,
  so a saved value is read back from the column it was written to.
- The app reads its own version from one constant beside the manifest, instead
  of asking a plugin for it. A release moves the two together.
- The web authentication and desktop web view packages come from their
  publishers again. The in-app web view keeps the local copy, because the
  published one needs WPE WebKit on Linux.

#### Fixed

- Pages failed with "libjpeg support was not compiled in" on Linux, because the
  decoder shipped with the app was built without its image libraries.
- Opening the reader fullscreen under Wayland froze the app.
- Reading a source that reads its own settings while installing failed silently.
- Progress arriving after the reader or player closed crashed the app.
- A chapter row with a scanlator failed to lay out.
- Decoded pages, the next chapter and the page cache were handled in ways that
  made reading stutter or grow without limit.
- The player crashed when chapter marks changed under the current index.
- A pre-release sorted after its final version in the update check.
- Extensions of a repository that is gone stayed listed after a refresh.
- The app icon had white corners wherever it was shown, because it had been
  saved from a JPEG, and the More screen drew the whole mark as a solid block.
- The installed Linux launcher icon was still the icon of the project this was
  forked from.
- The app aborted at startup on a machine without an audio mixer, before any
  window appeared. Volume control is now reported as unavailable instead.
- A second launch aborted on the database lock instead of saying the app is
  already open.
- The switch that turns logging on wrote no log file, which is why the failures
  below were invisible.
- The extension catalogue showed an empty page while the extensions were already
  stored, so no source could be installed.
- The release notes of the project described the app as the one it was forked
  from.

#### Removed

- The sideloading feed, which only ever pointed at releases that no longer
  exist. The iOS build is in the release for a sideloading tool to pick up.
- The release job that signed the iOS build with a paid certificate.
- The device information dependency, which only filled one line of the error
  report.

[Unreleased]: https://github.com/mangayomi-forked/mangayomi-f/compare/v1.0.0-alpha...legacy-ff
[v1.0.0-alpha]: https://github.com/mangayomi-forked/mangayomi-f/releases/tag/v1.0.0-alpha
