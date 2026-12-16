import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:mangayomi_core/database/isar.dart';
import 'package:mangayomi_core/models/manga.dart';
import 'package:mangayomi_core/models/settings.dart';
import 'package:mangayomi_core/models/source.dart';
import 'package:mangayomi_core/services/fetch_sources_list.dart';

void main() {
  late Directory databaseDirectory;

  final origin = Repo(
    name: 'Origin',
    jsonUrl: 'https://origin.test/index.json',
  );
  final fork = Repo(name: 'Fork', jsonUrl: 'https://fork.test/index.json');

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
      'mangayomi-removed-repo-',
    );
    isar = await Isar.open(
      [SettingsSchema, SourceSchema],
      directory: databaseDirectory.path,
      name: 'removed_repo_${databaseDirectory.path.hashCode}',
    );
    isar.writeTxnSync(() => isar.settings.putSync(Settings()));
  });

  tearDown(() async {
    await isar.close(deleteFromDisk: true);
    if (await databaseDirectory.exists()) {
      await databaseDirectory.delete(recursive: true);
    }
  });

  Source listing(int id, Repo? repo, {bool installed = false}) =>
      Source(id: id, version: '1.0.0', versionLast: '1.0.0')
        ..isAdded = installed
        ..isLocal = false
        ..sourceCode = installed ? 'code' : ''
        ..itemType = ItemType.manga
        ..repo = repo;

  List<int?> remaining() =>
      isar.sources.where().findAllSync().map((s) => s.id).toList();

  test('go once the repository is no longer in the list', () async {
    isar.writeTxnSync(
      () => isar.sources.putAllSync([listing(1, origin), listing(2, fork)]),
    );
    await removeListingsOfRemovedRepos(
      repos: [origin],
      offeredIds: {1},
      itemType: ItemType.manga,
    );
    expect(remaining(), [1]);
  });

  test('an installed extension stays, wherever it came from', () async {
    isar.writeTxnSync(
      () => isar.sources.putSync(listing(2, fork, installed: true)),
    );
    await removeListingsOfRemovedRepos(
      repos: const [],
      offeredIds: const {},
      itemType: ItemType.manga,
    );
    expect(remaining(), [2]);
  });

  test('one a current repository still offers stays', () async {
    // Recorded with no repository, or one since renamed, but offered.
    isar.writeTxnSync(() => isar.sources.putSync(listing(3, null)));
    await removeListingsOfRemovedRepos(
      repos: [origin],
      offeredIds: {3},
      itemType: ItemType.manga,
    );
    expect(remaining(), [3]);
  });

  test('a repository that could not be read keeps its listings', () async {
    isar.writeTxnSync(() => isar.sources.putSync(listing(4, origin)));
    await removeListingsOfRemovedRepos(
      repos: [origin],
      offeredIds: const {},
      itemType: ItemType.manga,
    );
    expect(remaining(), [4]);
  });

  test('the address is the same with a slash or capitals', () async {
    isar.writeTxnSync(() => isar.sources.putSync(listing(5, origin)));
    await removeListingsOfRemovedRepos(
      repos: [Repo(jsonUrl: 'HTTPS://origin.test/index.json/')],
      offeredIds: const {},
      itemType: ItemType.manga,
    );
    expect(remaining(), [5]);
  });
}
