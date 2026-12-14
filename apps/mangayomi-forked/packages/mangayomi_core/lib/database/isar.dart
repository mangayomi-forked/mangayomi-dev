/// The app's single Isar database handle.
///
/// Declared here so the business half owns its own storage handle instead of
/// reaching up into the entry point. The app assigns it in `main()` before the
/// first frame, and a worker isolate assigns its own copy once, in its own
/// memory space, when it starts.
library;

import 'package:isar_community/isar.dart';

/// The open database. Every query in the package reads it through this name.
late Isar isar;
