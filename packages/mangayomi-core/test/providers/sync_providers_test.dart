import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:mangayomi_core/database/isar.dart';
import 'package:mangayomi_core/models/sync_preference.dart';
import 'package:mangayomi_core/providers/sync_providers.dart';
import 'package:mangayomi_core/repositories/sync_preference_repository.dart';

void main() {
  late Directory directory;
  late ProviderContainer container;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final overrides = HttpOverrides.current;
    HttpOverrides.global = null;
    try {
      await Isar.initializeIsarCore(download: true);
    } finally {
      HttpOverrides.global = overrides;
    }
  });

  setUp(() async {
    directory = Directory.systemTemp.createTempSync('sync_providers');
    isar = await Isar.open(
      [SyncPreferenceSchema],
      directory: directory.path,
      name: 'sync_providers_${directory.path.hashCode}',
    );
    await isar.writeTxn(
      () => isar.syncPreferences.put(
        SyncPreference(
          syncOn: true,
          autoSyncFrequency: 300,
          server: SyncPreference.thisDeviceHost,
        )..syncId = 1,
      ),
    );
    container = ProviderContainer();
  });

  tearDown(() async {
    container.dispose();
    await isar.close(deleteFromDisk: true);
    if (directory.existsSync()) directory.deleteSync(recursive: true);
  });

  test('turning sync off and clearing the auto-sync frequency both land', () async {
    container.read(synchingProvider(syncId: 1));
    final notifier = container.read(synchingProvider(syncId: 1).notifier);

    await notifier.setSyncOn(false);
    await notifier.setAutoSyncFrequency(0);

    final stored = syncPreferenceRepository.getById(1)!;
    expect(stored.syncOn, isFalse);
    expect(stored.autoSyncFrequency, 0);

    final state = container.read(synchingProvider(syncId: 1));
    expect(state.syncOn, isFalse);
    expect(state.autoSyncFrequency, 0);
  });
}
