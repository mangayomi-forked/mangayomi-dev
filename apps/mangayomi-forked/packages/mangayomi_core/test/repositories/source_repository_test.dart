import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:mangayomi/main.dart' as app;
import 'package:mangayomi_core/models/manga.dart';
import 'package:mangayomi_core/models/settings.dart';
import 'package:mangayomi_core/models/source.dart';
import 'package:mangayomi_core/repositories/source_repository.dart';

final _repo = Repo(name: 'Curated', jsonUrl: 'https://example.test/index.json');

void main() {
  late Directory databaseDirectory;

  Future<void> openDb(CollectionSchema<Source> sources) async {
    app.isar = await Isar.open(
      [sources, SettingsSchema],
      directory: databaseDirectory.path,
      name: 'sources_${databaseDirectory.path.hashCode}',
    );
  }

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
      'mangayomi-sources-',
    );
    await openDb(SourceSchema);
    // The app reads its settings row by id.
    app.isar.writeTxnSync(() => app.isar.settings.putSync(Settings()..id = 227));
  });

  tearDown(() async {
    await app.isar.close(deleteFromDisk: true);
    if (await databaseDirectory.exists()) {
      await databaseDirectory.delete(recursive: true);
    }
  });

  Source listing(int id, String name) => Source(id: id, name: name, lang: 'en')
    ..versionLast = '1.0.0'
    ..itemType = ItemType.manga
    ..repo = _repo;

  /// Rewrites row [id] with its first property stored as a long, the way a
  /// build with another property layout leaves it behind: this build reads it
  /// as a string offset and cannot decode the row.
  Future<void> writeUnreadableRow(int id, String name) async {
    await app.isar.close(deleteFromDisk: false);
    await openDb(_unreadableSourceSchema);
    app.isar.writeTxnSync(() => app.isar.sources.putSync(listing(id, name)));
    await app.isar.close(deleteFromDisk: false);
    await openDb(SourceSchema);
  }

  test('an unreadable row is skipped, the others still come through', () async {
    app.isar.writeTxnSync(
      () => app.isar.sources.putAllSync([listing(1, 'Alpha'), listing(2, 'Beta')]),
    );
    await writeUnreadableRow(2, 'Beta');

    final listed = await sourceRepository
        .watchActiveVisibleByItemType(ItemType.manga)
        .first;

    expect(listed.map((source) => source.name), ['Alpha']);
    expect(sourceRepository.getByItemType(ItemType.manga), hasLength(1));
    expect(
      await sourceRepository.getNonLocalByItemType(ItemType.manga),
      hasLength(1),
    );
    expect(sourceRepository.getAddedByItemType(ItemType.manga), isEmpty);
  });

  test('an unreadable row reads as absent, so a repository can replace it', () async {
    app.isar.writeTxnSync(() => app.isar.sources.putSync(listing(2, 'Beta')));
    await writeUnreadableRow(2, 'Beta');

    expect(await sourceRepository.findByIdAsync(2), isNull);

    await sourceRepository.save(listing(2, 'Beta, listed again'));

    expect(await sourceRepository.findByIdAsync(2), isNotNull);
    final listed = await sourceRepository
        .watchActiveVisibleByItemType(ItemType.manga)
        .first;
    expect(listed.map((source) => source.name), ['Beta, listed again']);
  });
}

/// The Sources collection as this build declares it, with a writer that stores
/// the first property as a long instead of a string.
final _unreadableSourceSchema = CollectionSchema<Source>(
  id: SourceSchema.id,
  name: SourceSchema.name,
  properties: SourceSchema.properties,
  estimateSize: (source, offsets, allOffsets) => 4096,
  serialize: (source, writer, offsets, allOffsets) {
    writer.writeLong(offsets[0], 0x1FFFFF);
  },
  deserialize: (id, reader, offsets, allOffsets) => Source(id: id),
  deserializeProp: (reader, propertyId, offset, allOffsets) =>
      throw UnimplementedError(),
  idName: SourceSchema.idName,
  indexes: SourceSchema.indexes,
  links: SourceSchema.links,
  embeddedSchemas: SourceSchema.embeddedSchemas,
  getId: (source) => source.id!,
  getLinks: (source) => const [],
  attach: (collection, id, source) {},
  version: SourceSchema.version,
);
