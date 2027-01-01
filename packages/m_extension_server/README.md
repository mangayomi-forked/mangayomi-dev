# m_extension_server

Flutter plugin that starts and stops the extension server for the app. It holds
no server logic of its own:

- Android: starts the in-process Dalvik extension bridge.
- iOS device: starts the in-process OpenJDK Zero interpreter, loaded lazily
  without JIT.
- macOS, Linux, Windows: starts a standalone Java process.

```dart
await MExtensionServer().startServer(port);
await MExtensionServer().stopServer();
```

On iOS, `pod install` downloads checksum-pinned runtime artifacts and creates
`OpenJDKRuntime.xcframework`. The host must embed that framework without linking
it at launch; see Mangayomi's Podfile integration.

The iOS runtime supports physical devices only. The server listener pauses in
the background and resumes when the app becomes active.

## The server is the engine project

The server this plugin starts is a separate project, the engine:
<https://github.com/mangayomi-forked/M-Extension-Server>.

The engine owns its builds, its runtime bundles and its releases. A bundle is one
archive per desktop platform holding a Java 21 runtime and the engine jar; the
app downloads it from the engine's releases, never from this plugin's. A release
of this repository is a Flutter plugin version and nothing else: it publishes no
server bundle, and its version number says nothing about the engine version.

The iOS bundles are still pinned to the release that first provided them
(`1Selxo/Mangatan` for the OpenJDK framework and the device Java bundle,
`1Selxo/M-Extension-Server` for the server jar, see
`ios/PrepareEmbeddedRuntime.sh`); they move to the engine when the engine
publishes iOS assets.

## Third-party components

- Eclipse Temurin JRE 21, GPLv2 with the Classpath Exception, from
  <https://adoptium.net>; every bundle keeps the runtime's own legal files.
- MExtensionServer, Mozilla Public License 2.0, maintained in the engine
  repository above, where the source of the running version is available.

The JNI headers under `ios/include/` are the OpenJDK versions and keep their own
GPLv2 with Classpath Exception terms. The notices for the embedded iOS runtime
are in `ios/RuntimeSources/THIRD_PARTY_NOTICES.md`.
