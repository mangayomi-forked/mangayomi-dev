[mangayomi-forked/mangayomi-f](https://github.com/mangayomi-forked/mangayomi-f) is a release only repo. Do not try to do edits here. If you want to contribute to this app, the development repo is [mangayomi-forked/mangayomi-dev](https://github.com/mangayomi-forked/mangayomi-dev), and this repo's content can be find at [apps/mangayomi-f](https://github.com/mangayomi-forked/mangayomi-dev/tree/main/apps/mangayomi-f). So clone that repo and do contribution there.

# Mangayomi F

A fork of the Mangayomi reader and watcher, on the framework it used before the
rewrite. Sources come from extension repositories the user adds; the app ships
none.

Monorepo layout, commits, CI and release rules are in the repository root
`AGENTS.md`. This app lives in `apps/mangayomi-f/` on `main`.

## Where things are

- The shared core lives at `../../packages/mangayomi-core`: `lib/models/` stored
  models, `lib/services/` outside work, `lib/repositories/` storage,
  `lib/eval/` extensions, `lib/providers/` shared state, `lib/utils/` and
  `lib/l10n/` strings, and the native bridge under `lib/ffi/` and
  `lib/src/rust/`. Flutter, Riverpod, Isar. It is shared with
  `apps/mangayomi-f-shiori/` and consumed from `pubspec.yaml` by relative
  path, never by a published version or submodule. Core and app changes can
  land in the same pull request.
- `lib/` is the interface half: the screens under `lib/modules/`, `main.dart`,
  `router`, and the platform folders. It depends on the core; the core never
  imports it, and a check enforces that.
- The shared sync engine is at `../../../packages/mangayomi_sync/` and the Rust
  host crate at `../../../packages/mangayomi_sync_host/`; both are root
  packages shared with the Shiori app.
- Native: `rust/` and `rust_builder/` for the bridge, `go/` for its own module,
  `hook/build.dart` compiles the image decoder from `lib/native/image_decoder/`,
  `rust/src/api/sync_host.rs` is the Rust host API wrapper,
  `packages/volume_controller` is vendored.
- Generated code is committed and hand-edited, because the generators do not
  resolve against this Flutter. Stored models are read back by id: a new field
  takes the next id in declaration order, existing ids never move.

## Checks

From this directory: `flutter pub get`, `flutter analyze`, `flutter test`.
Tests mirror the sources under `test/`; the shared core's tests live in
`../../packages/mangayomi-core/test/`. Never cut a release build locally.
Releases run from the monorepo workflows on `main`.

See the root `AGENTS.md` for version placement, signing and release details.
