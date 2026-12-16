/// Compatibility import for the single Isar database handle.
///
/// The handle itself lives in `lib/database/isar.dart` so that both apps and
/// every core repository share one `isar` variable. Re-exporting it here keeps
/// the newer app's existing `repositories/db.dart` imports pointing at that
/// same handle.
library;

export 'package:mangayomi_core/database/isar.dart';
