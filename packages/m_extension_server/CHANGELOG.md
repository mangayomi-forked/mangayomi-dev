## Unreleased

#### Changed

* The documentation now states what the plugin is: it starts and stops the
  engine server, and the runtime bundles come from the engine repository's
  releases (`mangayomi-forked/M-Extension-Server`). A release of this repository is
  a plugin version only and publishes no server bundle.
* Removed the release `v1.0.8` and its tag: the engine it bundled predates
  extension library 1.6 and cannot load current Mihon extensions.

## 0.0.2

* **Windows / Linux / macOS**: added support for starting and stopping the
  extension server by launching a standalone Java JAR. The caller supplies
  the path to the `java` executable via the new `jvmPath` parameter and the
  path to the server JAR via `serverJarPath`.
* `startServer()` Dart API extended with named parameters `jvmPath` and
  `serverJarPath` (both optional on Android, required on desktop).

## 0.0.1

* Initial Android-only release.
## 0.0.4

* Add an embedded, interpreter-only OpenJDK Zero runtime for physical iOS devices.
* Bundle the iOS M-Extension-Server JAR and pause/resume it with app lifecycle.
