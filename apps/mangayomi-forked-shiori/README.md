<p align="center">
 <img width=180px height=180px src="assets/app_icons/icon_shiori.png"/>
</p>

<h1 align="center"> mangayomi-shiori </h1>

<p align="center">
The Shiori interface of the Mangayomi reader, sharing its business core with
the legacy fork.
</p>

## Branches

| Branch | What it is |
|--------|------------|
| `shiori` | The app on the Shiori interface. This is the branch that is built and worked on. |
| `main` | Reference only; it is not built. |

## Extensions
The app ships with no sources. Add the repository against our [mirror](https://github.com/mangayomi-forked/mangayomi-extensions).
You can also explore [keiyoushi's extension](https://github.com/keiyoushi/extensions).

## Building

Flutter stable and Rust installed through `rustup` are required. Linux also
needs `clang cmake ninja-build pkg-config libgtk-3-dev libwebkit2gtk-4.1-dev
libsoup-3.0-dev libsecret-1-dev libepoxy-dev libmpv-dev patchelf`.

```bash
git clone --recurse-submodules https://github.com/mangayomi-forked/mangayomi-forked-shiori.git
flutter pub get
flutter build linux --debug
```

## License

Apache-2.0, the same as the code this was forked from. The original copyright
notice is kept in `LICENSE`.

## Disclaimer

This app hosts no content. Everything it shows comes from extensions the user
adds, and those are the user's choice and responsibility.
