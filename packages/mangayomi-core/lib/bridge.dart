/// The generated bridge entry points the app uses directly.
///
/// The generated files live under `src/`; the app imports them through here so
/// it never reaches into another package's private directory.
library;

export 'src/rust/api/epub.dart';
export 'src/rust/frb_generated.dart';
