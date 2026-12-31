import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi_core/repositories/settings_repository.dart';

/// How many automatic backups to keep; 0 keeps all of them.
final autoBackupRetentionProvider =
    NotifierProvider<AutoBackupRetentionNotifier, int>(
      AutoBackupRetentionNotifier.new,
    );

class AutoBackupRetentionNotifier extends Notifier<int> {
  @override
  int build() {
    return settingsRepository.currentOrNull?.autoBackupRetentionCount ?? 0;
  }

  void set(int value) {
    state = value;
    settingsRepository.update((s) => s.autoBackupRetentionCount = value);
  }
}
