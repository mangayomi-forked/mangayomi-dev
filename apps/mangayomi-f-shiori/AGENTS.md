[mangayomi-forked/mangayomi-f-shiori](https://github.com/mangayomi-forked/mangayomi-f-shiori) is a release only repo. Do not try to do edits here. If you want to contribute to this app, the development repo is [mangayomi-forked/mangayomi-dev](https://github.com/mangayomi-forked/mangayomi-dev), and this repo's content can be find at [apps/mangayomi-f-shiori](https://github.com/mangayomi-forked/mangayomi-dev/tree/main/apps/mangayomi-f-shiori). So clone that repo and do contribution there.

# Mangayomi F Shiori

The Shiori interface of the Mangayomi reader and watcher, sharing its business
half with the legacy fork. Sources come from extension repositories the user
adds; the app ships none.

Monorepo layout, commits, CI and release rules are in the repository root
`AGENTS.md`. This app lives in `apps/mangayomi-f-shiori/` on `main`.

## Where things are

- The shared core lives at `../../packages/mangayomi-core`: `lib/models/` stored
  models, `lib/services/` outside work, `lib/repositories/` storage,
  `lib/eval/` extensions, `lib/providers/` shared state, `lib/utils/` and
  `lib/l10n/` strings, and the native bridge under `lib/ffi/` and
  `lib/src/rust/`. Flutter, Riverpod, Isar. It is shared with
  `apps/mangayomi-f/` and consumed from `pubspec.yaml` by relative path,
  never by a published version or submodule. Core and app changes can land in
  the same pull request.
- `lib/` is the interface half: the screens under `lib/modules/`, `main.dart`,
  `router`, and the platform folders. It depends on the core; the core never
  imports it, and a check enforces that.
- `packages/shiori/` is the design system;
  `packages/remote_webview_interceptor/` the sentinel web view.
- The shared sync engine is at `../../../packages/mangayomi_sync/` and the Rust
  host crate at `../../../packages/mangayomi_sync_host/`; both are root
  packages shared with the legacy app.
- Native: `rust/` and `rust_builder/` for the bridge, `go/` for its own module,
  `hook/build.dart` compiles the image decoder from `lib/native/image_decoder/`,
  `rust/src/api/sync_host.rs` is the Rust host API wrapper. The sync server
  lives at `apps/addons/mangayomi-sync-server/`.
- Generated code is committed and hand-edited, because the generators do not
  resolve against this Flutter. Stored models are read back by id: a new field
  takes the next id in declaration order, existing ids never move.
- Architecture and design contracts live in `docs/architecture/ARCHITECTURE.md`
  and `docs/design/DESIGN.md`.

## Checks

From this directory: `flutter pub get`, `flutter analyze`, `flutter test`.
Tests mirror the sources under `test/`; the shared core's tests live in
`../../packages/mangayomi-core/test/`. The architecture suite is
`test/core/architecture/architecture_test.dart`. Never cut a release build
locally. Releases run from the monorepo workflows on `main`.

See the root `AGENTS.md` for version placement, signing and release details.
