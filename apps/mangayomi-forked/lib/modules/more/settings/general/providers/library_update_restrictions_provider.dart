import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi_core/repositories/settings_repository.dart';

/// The entries every library update leaves alone, picked in one sheet.
///
/// Hand-written rather than generated: the provider generator is not run on
/// this branch, and the settings screen only reads and writes the whole set.
class LibraryUpdateRestrictions {
  const LibraryUpdateRestrictions({
    this.completed = false,
    this.unread = false,
    this.notStarted = false,
  });

  final bool completed;
  final bool unread;
  final bool notStarted;

  bool get isEmpty => !completed && !unread && !notStarted;
}

class LibraryUpdateRestrictionsNotifier
    extends Notifier<LibraryUpdateRestrictions> {
  @override
  LibraryUpdateRestrictions build() {
    final settings = settingsRepository.current;
    return LibraryUpdateRestrictions(
      completed: settings.libraryUpdateSkipCompleted ?? false,
      unread: settings.libraryUpdateSkipUnread ?? false,
      notStarted: settings.libraryUpdateSkipNotStarted ?? false,
    );
  }

  void set(LibraryUpdateRestrictions value) {
    state = value;
    settingsRepository.update((s) {
      s.libraryUpdateSkipCompleted = value.completed;
      s.libraryUpdateSkipUnread = value.unread;
      s.libraryUpdateSkipNotStarted = value.notStarted;
    });
  }
}

final libraryUpdateRestrictionsProvider =
    NotifierProvider<
      LibraryUpdateRestrictionsNotifier,
      LibraryUpdateRestrictions
    >(LibraryUpdateRestrictionsNotifier.new);
