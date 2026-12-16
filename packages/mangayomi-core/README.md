# mangayomi_core

The business half of the Mangayomi app: data models, services, storage,
extension evaluation, shared state, utilities, translations, and the native
bridge.

The app depends on this package and owns every screen. Nothing here renders a
page; it holds the work the screens do.

## In this monorepo

Both apps consume this package by relative path from `pubspec.yaml`:
`../../packages/mangayomi-core` (from `apps/mangayomi-forked/` and
`apps/mangayomi-forked-shiori/`). It is shared by both apps from
`packages/mangayomi-core/`; edit it here, not through a submodule or a
published version. Its checks:

```bash
cd packages/mangayomi-core
flutter pub get
flutter analyze
flutter test
sh tool/check_boundary.sh
```

## License

Apache-2.0, the same as the app. See `LICENSE`.
