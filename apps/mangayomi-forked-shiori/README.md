<p align="center">
 <img width=180px height=180px src="assets/app_icons/icon_shiori.png"/>
</p>

<h1 align="center"> mangayomi-shiori </h1>

<p align="center">
The Shiori interface of the Mangayomi reader, sharing its business core with
the legacy fork.
</p>

## Source and releases

Source development lives in [mangayomi-dev](https://github.com/mangayomi-forked/mangayomi-dev),
under `apps/mangayomi-forked-shiori/`, sharing the core package at
`packages/mangayomi-core/` with the legacy fork. The release-only
`mangayomi-forked-shiori` repository receives a flat copy of this app directory
from `main` when a release is built.

## Extensions
The app ships with no sources. Add the repository against our [mirror](https://github.com/mangayomi-forked/mangayomi-extensions).
You can also explore [keiyoushi's extension](https://github.com/keiyoushi/extensions).

## Building

Flutter stable and Rust installed through `rustup` are required. Linux also
needs `clang cmake ninja-build pkg-config libgtk-3-dev libwebkit2gtk-4.1-dev
libsoup-3.0-dev libsecret-1-dev libepoxy-dev libmpv-dev patchelf`.

```bash
git clone https://github.com/mangayomi-forked/mangayomi-dev.git
cd mangayomi-dev/apps/mangayomi-forked-shiori
flutter pub get
flutter build linux --debug
```

## License

Apache-2.0, the same as the code this was forked from. The original copyright
notice is kept in `LICENSE`.

## Disclaimer

This app hosts no content. Everything it shows comes from extensions the user
adds, and those are the user's choice and responsibility.
