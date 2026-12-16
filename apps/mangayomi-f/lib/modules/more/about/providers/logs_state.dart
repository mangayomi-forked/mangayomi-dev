import 'package:mangayomi_core/repositories/settings_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
part 'logs_state.g.dart';

@riverpod
class LogsState extends _$LogsState {
  @override
  bool build() {
    return settingsRepository.current.enableLogs ?? false;
  }

  /// Persists the switch, and only answers once it is saved: the writer is
  /// started from the value the user chose, and the next launch has to read
  /// the same value back or logging silently stops after a restart.
  Future<void> set(bool value) async {
    state = value;
    await settingsRepository.update((s) => s.enableLogs = value);
  }
}
