import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi_core/repositories/settings_repository.dart';

/// How long the app may be away before it locks, in minutes.
final appLockDelayStateProvider = NotifierProvider<AppLockDelayState, int>(
  AppLockDelayState.new,
);

class AppLockDelayState extends Notifier<int> {
  @override
  int build() => settingsRepository.current.appLockDelayMinutes ?? 0;

  void set(int value) {
    state = value;
    settingsRepository.update((s) => s.appLockDelayMinutes = value);
  }
}
