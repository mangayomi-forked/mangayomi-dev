import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:mangayomi/main.dart' as app;
import 'package:mangayomi_core/models/manga.dart';
import 'package:mangayomi_core/models/settings.dart';
import 'package:mangayomi_core/models/source.dart';

void main() {
  late Directory databaseDirectory;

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
    databaseDirectory = await Directory.systemTemp.createTemp(
      'mangayomi-update-repo-',
    );
    app.isar = await Isar.open(
      [SettingsSchema, SourceSchema],
      directory: databaseDirectory.path,
      name: 'update_repo_${databaseDirectory.path.hashCode}',
    );
  });

  tearDown(() async {
    await app.isar.close(deleteFromDisk: true);
    if (await databaseDirectory.exists()) {
      await databaseDirectory.delete(recursive: true);
    }
  });

  test('where a pending update comes from survives a read', () async {
    final source = Source(id: 1, name: 'Extension', version: '1.0.0')
      ..isAdded = true
      ..itemType = ItemType.manga
      ..repo = Repo(name: 'Origin', jsonUrl: 'https://origin.test/index.json')
      ..updateRepo = Repo(
        name: 'Fork',
        jsonUrl: 'https://fork.test/index.json',
      );
    await app.isar.writeTxn(() async => app.isar.sources.put(source));

    final stored = await app.isar.sources.get(1);
    expect(stored!.updateRepo!.name, 'Fork');
    expect(stored.updateRepo!.jsonUrl, 'https://fork.test/index.json');
  });

  test('an extension without a pending update has none', () async {
    await app.isar.writeTxn(
      () async => app.isar.sources.put(Source(id: 2, name: 'Plain')),
    );

    final stored = await app.isar.sources.get(2);
    expect(stored!.updateRepo, isNull);
  });
}
