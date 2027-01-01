<p align="center">
 <img width=180px height=180px src="./assets/icon.png"/>
</p>

> 🔍 If you are looking for the app releases, please check out [Mangayomi F](https://github.com/mangayomi-forked/mangayomi-f) or [Mangayomi F Shiori](https://github.com/mangayomi-forked/mangayomi-f-shiori).
> 
> 📦 If you wish to host your own sync server, checkout [Mangayomi Sync Server](https://github.com/mangayomi-forked/mangayomi-sync-server).

# mangayomi-dev

One development home for the **2 Mangayomi apps**, the core they share, and
the sync server:

- `apps/mangayomi-f/`: the fork on the framework it used before the
  Shiori rewrite.
- `apps/mangayomi-f-shiori/`: the app on the Shiori interface.
- `apps/addons/mangayomi-sync-server/`: the sync server command-line program.
  It depends only on the shared root sync packages, never on the core or the
  apps.
- `apps/addons/M-Extension-Server/`: the extension server engine, a git
  submodule pinned to a release tag. It builds and releases on its own; the
  apps download its release bundles.
- `packages/mangayomi-core/`: the business half shared by both apps, holding
  models, services, storage, extension evaluation, shared state, utilities,
  translations, and the native bridge.
- `packages/mangayomi_sync/`: the pure-Dart sync protocol shared by the core,
  both apps, and the sync server; `packages/mangayomi_sync_host/`: the Rust
  mutual-TLS host crate shared by both apps and the sync server.

Both apps depend on the core by relative path
(`../../packages/mangayomi-core`), never by a published version.

The extension server engine is a git submodule at
`apps/addons/M-Extension-Server`, pinned to a release tag, never to a branch
head. Update the submodule by checking out a tagged release inside the
submodule and committing the updated pointer.

## Clone

```bash
git clone https://github.com/mangayomi-forked/mangayomi-dev.git
cd mangayomi-dev
```

Normally submodules are not needed; a plain clone is enough. Only when
working on the extension server engine, fetch the submodule:

```bash
git submodule update --init
```

## Building and checks

Flutter stable and Rust installed through `rustup` are required. Each project
has its own `pubspec.yaml`; run commands inside the project directory:

```bash
# inside apps/mangayomi-f, apps/mangayomi-f-shiori, or packages/mangayomi-core
flutter pub get
flutter analyze
flutter test

# inside packages/mangayomi_sync
dart pub get
dart analyze
dart test

# inside packages/mangayomi_sync_host
cargo test

# inside apps/addons/mangayomi-sync-server (native build first)
(cd native && cargo build)
dart pub get
dart analyze
dart test
```

The core boundary check runs from the repository root:

```bash
sh packages/mangayomi-core/tool/check_boundary.sh
```

To build an app locally, run `flutter build linux --debug` from its directory.
See each app's `README.md` for the Linux system packages.

## Contributing

Work lands on `main` as a single pull request. Because the core is a relative
path dependency, one pull request can change `packages/mangayomi-core/` and
either or both apps together; keep core changes compatible with both apps. Use
conventional commit messages.

CI runs analyzer and tests for both apps, the core, the shared sync packages
and the sync server addon, plus the core boundary check. The required
`merge-gate` check must pass before merge. See `AGENTS.md` for the full checks,
CI, and release rules.

## Releasing

`mangayomi-f`, `mangayomi-f-shiori` and `mangayomi-sync-server` are
release-only repositories: they receive a flat copy of the corresponding
directory under `apps/` from `main` when a release is built. A version bump in
an app's or the sync server's `pubspec.yaml` triggers its release workflow.
Source changes go here, never in the release-only repositories.

Running `Sync Release Repositories` manually syncs an app and the core into one
or both app repositories, or the sync server and shared packages into its
repository, without building a release. Changelog changes sync the release
repository's `CHANGELOG.md` and update its release message.

## Extensions

Neither app ships sources. Add extension repositories against our
[mirror](https://github.com/mangayomi-forked/mangayomi-extensions), or explore
[keiyoushi's extensions](https://github.com/keiyoushi/extensions).

## License

Apache-2.0. Each project, including the sync server addon, keeps its own
`LICENSE` and original copyright notice.
