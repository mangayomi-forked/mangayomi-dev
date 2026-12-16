# mangayomi-shiori

The Shiori interface of the Mangayomi reader and watcher, sharing its business
half with the legacy fork. Sources come from extension repositories the user
adds; the app ships none.

## Branches

`shiori` is the app. `main` is reference only: read it, never build or push to
it.

## Where things are

- `packages/mangayomi_core/` is the business half: `lib/models/` stored models,
  `lib/services/` outside work, `lib/repositories/` storage, `lib/eval/`
  extensions, `lib/providers/` shared state, `lib/utils/` and `lib/l10n/`
  strings, and the native bridge under `lib/ffi/` and `lib/src/rust/`. Flutter,
  Riverpod, Isar. It is a submodule of its own repository
  (`mangayomi-core-package`, branch `main`): clone with
  `git clone --recurse-submodules`, and commit a change there first, then the
  pointer here. The app depends on it by path, never by a published version, so
  the two halves are edited and tested together.
- `lib/` is the interface half: the screens under `lib/modules/`, `main.dart`,
  `router`, and the platform folders. It depends on the package; the package
  never imports it, and a check enforces that.
- `packages/shiori/` is the design system; `packages/mangayomi_sync/` the shared
  sync format; `packages/remote_webview_interceptor/` the sentinel web view.
- Native: `rust/` and `rust_builder/` for the bridge, `go/` for its own module,
  `hook/build.dart` compiles the image decoder from `lib/native/image_decoder/`,
  `server/` is the sync server.
- Generated code is committed and hand-edited, because the generators do not
  resolve against this Flutter. Stored models are read back by id: a new field
  takes the next id in declaration order, existing ids never move.

## Checks

`flutter analyze` and `flutter test`. Tests
mirror the sources under `test/`, and the package's under
`packages/mangayomi_core/test/`. Never cut a release build locally.

## CI and releasing

`ci.yml` runs analyzer and tests on every push to `shiori` that changes more
than documentation; a documentation-only push runs no workflow.

`release.yml` starts on a push when the version in `pubspec.yaml` has no release
yet, on a `v*` tag, or by hand. To release, put the version in two places -
`version:` in `pubspec.yaml`, which names the artifacts, and the constant in
`lib/utils/app_version.dart`, which is what the running
app reports - and push.
That push builds every platform and creates the release and tag only if every
job passed; a push whose version already has a release builds nothing. Ordinary
work never touches either version. The changelog is written
after the release exists, as its own commit.

Android is signed with the fork's own key, kept in the repository secrets and
backed up outside the repository; losing it forces every installed user to
reinstall. Windows, macOS and iOS builds are unsigned. The AppImage bundles its
own libraries, the `.deb` and `.rpm` take `mpv` from the system.

## Commits

Conventional commits (`feat`, `fix`, `ci`, `chore`, `test`, `docs`). Subject is
the code and a short phrase, reasoning in the body, one concern per commit, no
version bump. `README.md`, `AGENTS.md` and `CHANGELOG.md` need
approval before pushing.

## Never

No `ignore:`, `ignore_for_file:` or `@Suppress`; fix the cause. No secrets in the
repository.
