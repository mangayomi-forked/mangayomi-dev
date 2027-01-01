/// Process-wide signal that the active reader or player route is being
/// replaced by another chapter or episode (via `pushReplacement`), rather than
/// closed.
///
/// The old route's `dispose()` runs after the replacement is created, and a
/// replacement can also report a pop, so without this flag it would clobber
/// the new route's fullscreen / system UI state. Every chapter or episode
/// switch marks it; the disposing route consumes it, and a route's pop handler
/// checks [isNavigatingToChapter] to keep full screen for the replacement.
abstract final class ReaderChapterNavigation {
  static bool _isNavigatingToChapter = false;

  /// Whether a chapter or episode switch is in progress.
  static bool get isNavigatingToChapter => _isNavigatingToChapter;

  /// Marks that the current reader or player is about to be replaced.
  static void markNavigatingToChapter() => _isNavigatingToChapter = true;

  /// Clears the flag, e.g. when the replacement failed.
  static void reset() => _isNavigatingToChapter = false;

  /// Returns whether a chapter switch was in progress and clears the flag.
  static bool consume() {
    final value = _isNavigatingToChapter;
    _isNavigatingToChapter = false;
    return value;
  }
}
