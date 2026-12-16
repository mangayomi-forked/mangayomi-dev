# mangayomi_core

The business half of the Mangayomi app: data models, services, storage,
extension evaluation, shared state, utilities, translations, and the native
bridge.

The app depends on this package and owns every screen. Nothing here renders a
page; it holds the work the screens do.

For any App using this core, It is recommended to add this as a submodule and use file path in pub.spec. For your convenience to testing.

## License

Apache-2.0, the same as the app. See `LICENSE`.
