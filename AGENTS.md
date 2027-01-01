# mangayomi-dev

Monorepo instructions for `mangayomi-dev`. Each app directory keeps its own
`AGENTS.md` for app-specific layout.

## Suggestion
- When testing android, try to do `flutter run` not `flutter build`, or If build, declare 
the architecture flag.
- for small edits, do hot reload or hot restart. 

## Layout

- `apps/mangayomi-f/`: the fork on the framework it used before the
  Shiori rewrite.
- `apps/mangayomi-f-shiori/`: the app on the Shiori interface.
- `apps/addons/mangayomi-sync-server/`: the sync server command-line program
  (Dart CLI plus a Rust native library). It depends only on the shared root
  packages `packages/mangayomi_sync/` and `packages/mangayomi_sync_host/`,
  never on `packages/mangayomi-core/` or either app.
- `apps/addons/M-Extension-Server/`: the extension server engine, a git
  submodule pinned to a release tag. It is developed and released in its own
  repository; update the submodule only by checking out a tagged release and
  committing the updated gitlink, never to a branch head.
- `packages/mangayomi-core/`: the business half shared by both apps:
  `lib/models/` stored models, `lib/services/` outside work,
  `lib/repositories/` storage, `lib/eval/` extensions, `lib/providers/` shared
  state, `lib/utils/` and `lib/l10n/` strings, and the native bridge under
  `lib/ffi/` and `lib/src/rust/`. Flutter, Riverpod, Isar.
- `packages/mangayomi_sync/`: the pure-Dart sync protocol shared by the core,
  both apps and the sync server. `packages/mangayomi_sync_host/`: the Rust
  mutual-TLS sync host crate shared by both app Rust crates and the sync
  server's native library.
- `packages/m_extension_server/`: the Flutter plugin package that starts and
  stops the extension server (Android embedded bridge, iOS embedded runtime,
  desktop Java process). Core consumes it by relative path
  `../m_extension_server`; both apps also list it at
  `../../packages/m_extension_server`.
- Both app `pubspec.yaml` files consume the core by relative path:
  `../../packages/mangayomi-core`. The app depends on it by path, never by a
  published version. The core never imports the app; the app imports core by
  package URI only and never reaches into core by filesystem path. The shared
  root packages are consumed by relative path the same way.
- The only submodule is `apps/addons/M-Extension-Server`; do not add other submodules.
- `.github/` at the repository root owns all workflows and templates. Do not
  add app-local `.github/` directories or workflow files.

`main` is the only development branch. Source for both apps, the core, the
addon and the shared sync packages lands there; app and addon directories are
copied flat into their release-only repositories when released.

## Checks

In each touched project directory (`apps/mangayomi-f/`,
`apps/mangayomi-f-shiori/`, `packages/mangayomi-core/`):

```bash
flutter pub get
flutter analyze
flutter test
```

For the pure-Dart sync package (`packages/mangayomi_sync/`): `dart pub get`,
`dart analyze` and `dart test`. For the Rust host crate
(`packages/mangayomi_sync_host/`): `cargo test`. For the extension server
plugin package (`packages/m_extension_server/`): `flutter pub get` and
`flutter analyze`.

For the sync server addon (`apps/addons/mangayomi-sync-server/`), build its
native library first, then check the Dart side:

```bash
cd apps/addons/mangayomi-sync-server/native && cargo build
cd apps/addons/mangayomi-sync-server && dart pub get && dart analyze && dart test
```

From the repository root, also run the core boundary check:

```bash
sh packages/mangayomi-core/tool/check_boundary.sh
```

Tests mirror the sources under each project's `test/`. The Shiori architecture
suite (`apps/mangayomi-f-shiori/test/core/architecture/architecture_test.dart`)
enforces app/core boundaries and runs the core boundary script. Never cut a
release build locally.

## CI

Root workflows in `.github/workflows/` run analyzer and tests for both apps,
the core, the shared sync packages and the sync server addon, plus the core
boundary check. The app and core CI workflows trigger on
`packages/mangayomi_sync/**` and `packages/mangayomi_sync_host/**` as well as
their own paths. The reusable `.github/workflows/ci-sync-server.yml` (job
`sync server check`) covers the addon and shared sync packages, and triggers on
`apps/addons/mangayomi-sync-server/**`, `packages/mangayomi_sync/**`,
`packages/mangayomi_sync_host/**` and its own workflow file.

Pull request automation classifies changes as core, addon (files under
`apps/addons/`), ui or other, and runs the matching checks. The required
`merge-gate` check aggregates the required jobs; `merge-gate` must be green
before merge. Documentation-only changes skip the build and test jobs.

## Releasing

Releases run from root workflows on `main`. To release an app, put the version
in two places in that app directory: `version:` in `pubspec.yaml`, which names
the artifacts, and the constant in `lib/utils/app_version.dart`, which is what
the running app reports. Ordinary work never touches either version. A version
in `pubspec.yaml` that has no release yet starts the release workflow, which
dispatches the matching release-only repository; a manual run retries it. Every
platform is built there, and the release and tag are created only if every job
passed. The changelog is written after the release exists, as its own commit. A
changelog change dispatches the release-only repository's `release-notes`
workflow, which syncs `CHANGELOG.md` into that repository and updates its own
release message. Running `Sync Release Repositories` manually syncs app and core
files into one or both release-only repositories (`both`, `mangayomi-f`,
or `mangayomi-f-shiori`), or the addon and shared packages into its release
repository (`mangayomi-sync-server`, or `all` for every release repository),
without building or creating a release. A repository secret named
`RELEASE_TOKEN` must exist on this repository with permission only to trigger
workflows (dispatch) in all three release-only repositories.

The workflow copies the app directory flat into its release-only repository
(`mangayomi-f` or `mangayomi-f-shiori`). Release-only repositories are
generated from `main`; never edit them by hand for source, except that their
workflow files are deployed by hand from the templates under
`.github/release-only/` (a known limitation: the target repository must be
created and its workflows copied in before any dispatcher runs).

The sync server releases from its own repository `mangayomi-sync-server`. Its
version lives in two places in the addon: `version:` in
`apps/addons/mangayomi-sync-server/pubspec.yaml`, which names the archives and
drives the release trigger, and `serverVersion` in
`apps/addons/mangayomi-sync-server/lib/src/admin.dart`, which `--version`, the
admin API and status report. The release tag is `v<version>`. The root
dispatcher `.github/workflows/release-sync-server.yml` triggers on a
`pubspec.yaml` version change and dispatches the release-only repository's
`release.yml`; `.github/workflows/release-notes-sync-server.yml` triggers on
`apps/addons/mangayomi-sync-server/CHANGELOG.md` and dispatches its
`release-notes.yml`. Both dispatchers and the manual sync require
`RELEASE_TOKEN` to have workflow dispatch access to `mangayomi-sync-server`.
The addon must never depend on `mangayomi-core` or either app.

Android is signed with the fork's own key, kept in repository secrets and
backed up outside the repository; losing it forces every installed user to
reinstall. Windows, macOS and iOS builds are unsigned. The AppImage bundles its
own libraries; the `.deb` and `.rpm` take `mpv` from the system.

## M-Extension-Server compatibility

Every app release must declare the M-Extension-Server compatibility range it
accepts (the `extensionServerCompatibility` constant in each app's
`extension_server_utils.dart`). Engine update selection only offers releases
inside that range; drafts, prereleases and incompatible versions are skipped.
Raising the accepted range requires an app version bump, so older app versions
keep receiving only the engine releases they were built for and never receive
an incompatible engine update. For the four-part engine versions, `^x.y.z.w`
accepts newer revisions in the same `x.y.z` line (for example `^1.0.9.4` does
not accept `1.0.10.0`). The range check itself is shared from
`packages/mangayomi-core/lib/utils/extension_server_compatibility.dart`.

## Sync API compatibility

The sync wire protocol has its own API line (`syncApiVersion` in
`packages/mangayomi_sync/lib/src/api_version.dart`), separate from app release
versions: builds sharing major.minor sync, and a missing version counts as the
`0.1.0` baseline. The standalone sync server's version `0.y.x` must share major
and minor with the API line. See `.agents/skills/sync-server-api/SKILL.md` for
the wire behavior, mismatch messages and bump steps.

## App-specific facts

- Generated code is committed and hand-edited, because the generators do not
  resolve against this Flutter. Stored models are read back by id: a new field
  takes the next id in declaration order, existing ids never move.
- Native: `rust/` and `rust_builder/` for the bridge, `go/` for its own module,
  `hook/build.dart` compiles the image decoder from `lib/native/image_decoder/`.
  `apps/mangayomi-f/packages/volume_controller` is vendored. Both app Rust
  crates depend on the shared root crate `packages/mangayomi_sync_host/` and
  expose the `rust/src/api/sync_host.rs` wrapper; the generated Dart bindings
  live in `packages/mangayomi-core/lib/src/rust/`.
- Shiori extras: `packages/shiori/` is the design system,
  `packages/remote_webview_interceptor/` the sentinel web view. The sync engine
  lives at root `packages/mangayomi_sync/` and the host crate at
  `packages/mangayomi_sync_host/`; the sync server addon lives at
  `apps/addons/mangayomi-sync-server/` and shares only those two root packages
  with the apps and core.
- Addon: `apps/addons/mangayomi-sync-server/native/` is its Rust native
  library, `lib/` the Dart CLI, admin API and SQLite store, `tool/package.dart`
  the packaging tool, and `CHANGELOG.md` its changelog.
- Platform folders (`android/`, `ios/`, `linux/`, `macos/`, `windows/`) stay
  with each app.

## Commits

Conventional commits (`feat`, `fix`, `ci`, `chore`, `test`, `docs`). Subject is
the code or area and a short phrase, reasoning in the body, one concern per
commit, no version bump. `README.md`, `AGENTS.md` and `CHANGELOG.md` need
approval before pushing.

## Never

No `ignore:`, `ignore_for_file:` or `@Suppress`; fix the cause. No secrets in
the repository. Do not add submodules beyond `apps/addons/M-Extension-Server`,
app-local `.github/` folders, or hand-edited release-only repositories.
