import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi_core/models/update.dart';
import 'package:mangayomi_core/repositories/settings_repository.dart';

/// When Updates was last opened, as epoch milliseconds (0 if never). The
/// navigation badge counts only what was found after it, the way Mihon's
/// does, so it clears on a visit instead of counting every unread chapter.
///
/// Hand-written rather than generated: the provider generator is not run on
/// this branch.
class UpdatesLastSeenNotifier extends Notifier<int> {
  @override
  int build() => settingsRepository.current.updatesLastSeenAt ?? 0;

  void markSeen() {
    final now = DateTime.now().millisecondsSinceEpoch;
    state = now;
    settingsRepository.updateLocalState((s) => s.updatesLastSeenAt = now);
  }
}

final updatesLastSeenProvider = NotifierProvider<UpdatesLastSeenNotifier, int>(
  UpdatesLastSeenNotifier.new,
);

/// Whether the update count shows on the Updates navigation icon, on by
/// default.
class ShowUpdatesBadgeNotifier extends Notifier<bool> {
  @override
  bool build() => settingsRepository.current.showUpdatesBadge ?? true;

  void set(bool value) {
    state = value;
    settingsRepository.update((s) => s.showUpdatesBadge = value);
  }
}

final showUpdatesBadgeProvider =
    NotifierProvider<ShowUpdatesBadgeNotifier, bool>(
      ShowUpdatesBadgeNotifier.new,
    );

/// The unread [updates] found after [lastSeenAt]. An update's date is when the
/// library update found its chapter, in epoch milliseconds.
int countNewUpdates(Iterable<Update> updates, int lastSeenAt) =>
    updates.where((u) => (int.tryParse(u.date ?? '') ?? 0) > lastSeenAt).length;
