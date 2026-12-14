import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi_core/repositories/settings_repository.dart';

/// Keeps series and chapter names out of the background work notification.
final hideNotificationContentStateProvider =
    NotifierProvider<HideNotificationContentState, bool>(
      HideNotificationContentState.new,
    );

class HideNotificationContentState extends Notifier<bool> {
  @override
  bool build() =>
      settingsRepository.current.hideNotificationContent ?? false;

  void set(bool value) {
    state = value;
    settingsRepository.update((s) => s.hideNotificationContent = value);
  }
}
