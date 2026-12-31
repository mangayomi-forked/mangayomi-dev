import 'dart:io';

/// The built Rust crate of either app, looked up from this package's root.
/// Null when neither app has built it for this machine.
///
/// Build it first (`cargo build --lib` in apps/mangayomi-f/rust or
/// apps/mangayomi-f-shiori/rust); the tests that need it are skipped otherwise.
File? findRustLibrary() {
  final fileName = switch (Platform.operatingSystem) {
    'macos' => 'librust_lib_mangayomi.dylib',
    'linux' => 'librust_lib_mangayomi.so',
    _ => 'rust_lib_mangayomi.dll',
  };
  for (final app in ['mangayomi-f', 'mangayomi-f-shiori']) {
    final file = File('../../apps/$app/rust/target/debug/$fileName');
    if (file.existsSync()) return file.absolute;
  }
  return null;
}
