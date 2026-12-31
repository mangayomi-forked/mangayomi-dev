import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:mangayomi_core/models/sync_preference.dart';

/// The SyncPreference schema as generated before the device sync fields were
/// added: the same eight properties, ids and layout order.
const _oldSyncPreferenceSchema = CollectionSchema<SyncPreference>(
  name: r'Sync Preference',
  id: 2788277548653279925,
  properties: {
    r'authToken': PropertySchema(
      id: 0,
      name: r'authToken',
      type: IsarType.string,
    ),
    r'autoSyncFrequency': PropertySchema(
      id: 1,
      name: r'autoSyncFrequency',
      type: IsarType.long,
    ),
    r'email': PropertySchema(id: 2, name: r'email', type: IsarType.string),
    r'lastSync': PropertySchema(id: 3, name: r'lastSync', type: IsarType.long),
    r'server': PropertySchema(id: 4, name: r'server', type: IsarType.string),
    r'sessionToken': PropertySchema(
      id: 5,
      name: r'sessionToken',
      type: IsarType.string,
    ),
    r'since': PropertySchema(id: 6, name: r'since', type: IsarType.long),
    r'syncOn': PropertySchema(id: 7, name: r'syncOn', type: IsarType.bool),
  },
  estimateSize: _oldEstimateSize,
  serialize: _oldSerialize,
  deserialize: _oldDeserialize,
  deserializeProp: _oldDeserializeProp,
  idName: r'syncId',
  indexes: {},
  links: {},
  embeddedSchemas: {},
  getId: _oldGetId,
  getLinks: _oldGetLinks,
  attach: _oldAttach,
  version: Isar.version,
);

int _oldEstimateSize(
  SyncPreference object,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  var bytesCount = offsets.last;
  for (final value in [
    object.authToken,
    object.email,
    object.server,
    object.sessionToken,
  ]) {
    if (value != null) bytesCount += 3 + value.length * 3;
  }
  return bytesCount;
}

void _oldSerialize(
  SyncPreference object,
  IsarWriter writer,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  writer.writeString(offsets[0], object.authToken);
  writer.writeLong(offsets[1], object.autoSyncFrequency);
  writer.writeString(offsets[2], object.email);
  writer.writeLong(offsets[3], object.lastSync);
  writer.writeString(offsets[4], object.server);
  writer.writeString(offsets[5], object.sessionToken);
  writer.writeLong(offsets[6], object.since);
  writer.writeBool(offsets[7], object.syncOn);
}

SyncPreference _oldDeserialize(
  Id id,
  IsarReader reader,
  List<int> offsets,
  Map<Type, List<int>> allOffsets,
) {
  return SyncPreference(
    authToken: reader.readStringOrNull(offsets[0]),
    autoSyncFrequency: reader.readLongOrNull(offsets[1]) ?? 0,
    email: reader.readStringOrNull(offsets[2]),
    lastSync: reader.readLongOrNull(offsets[3]),
    server: reader.readStringOrNull(offsets[4]),
    sessionToken: reader.readStringOrNull(offsets[5]),
    since: reader.readLongOrNull(offsets[6]),
    syncId: id,
    syncOn: reader.readBoolOrNull(offsets[7]) ?? false,
  );
}

P _oldDeserializeProp<P>(
  IsarReader reader,
  int propertyId,
  int offset,
  Map<Type, List<int>> allOffsets,
) {
  switch (propertyId) {
    case 0:
      return (reader.readStringOrNull(offset)) as P;
    case 1:
      return (reader.readLongOrNull(offset) ?? 0) as P;
    case 2:
      return (reader.readStringOrNull(offset)) as P;
    case 3:
      return (reader.readLongOrNull(offset)) as P;
    case 4:
      return (reader.readStringOrNull(offset)) as P;
    case 5:
      return (reader.readStringOrNull(offset)) as P;
    case 6:
      return (reader.readLongOrNull(offset)) as P;
    case 7:
      return (reader.readBoolOrNull(offset) ?? false) as P;
    default:
      throw IsarError('Unknown property with id $propertyId');
  }
}

Id _oldGetId(SyncPreference object) => object.syncId ?? Isar.autoIncrement;

List<IsarLinkBase<dynamic>> _oldGetLinks(SyncPreference object) => [];

void _oldAttach(IsarCollection<dynamic> col, Id id, SyncPreference object) {
  object.syncId = id;
}

void main() {
  late Directory dir;

  setUpAll(() async {
    await Isar.initializeIsarCore(download: true);
  });

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('mangayomi-sync-pref-upgrade-');
  });

  tearDown(() async {
    if (await dir.exists()) await dir.delete(recursive: true);
  });

  test('rows written with the old schema read back with the new one', () async {
    final oldDb = await Isar.open(
      [_oldSyncPreferenceSchema],
      directory: dir.path,
      name: 'prefs',
    );
    final written = SyncPreference(
      authToken: 'auth',
      autoSyncFrequency: 15,
      email: 'user@example.com',
      lastSync: 123456,
      server: 'https://sync.example.com:53319',
      sessionToken: 'session',
      since: 42,
      syncOn: true,
    )..syncId = 1;
    try {
      await oldDb.writeTxn(() => oldDb.syncPreferences.put(written));
    } finally {
      await oldDb.close(deleteFromDisk: false);
    }

    final db = await Isar.open(
      [SyncPreferenceSchema],
      directory: dir.path,
      name: 'prefs',
    );
    try {
      final back = await db.syncPreferences.get(1);
      expect(back, isNotNull);
      expect(back!.authToken, 'auth');
      expect(back.autoSyncFrequency, 15);
      expect(back.email, 'user@example.com');
      expect(back.lastSync, 123456);
      expect(back.server, 'https://sync.example.com:53319');
      expect(back.sessionToken, 'session');
      expect(back.since, 42);
      expect(back.syncOn, isTrue);
      expect(back.hostAddresses, isNull);
      expect(back.hostEnabled, isFalse);
      expect(back.hostFingerprint, isNull);
    } finally {
      await db.close(deleteFromDisk: true);
    }
  });

  test(
    'Isar keeps no schema copy, so the old layout still reads new rows',
    () async {
      final db = await Isar.open(
        [SyncPreferenceSchema],
        directory: dir.path,
        name: 'prefs',
      );
      try {
        final written = SyncPreference(
          authToken: 'auth',
          autoSyncFrequency: 15,
          email: 'user@example.com',
          lastSync: 123456,
          server: 'https://sync.example.com:53319',
          sessionToken: 'session',
          since: 42,
          syncOn: true,
          hostAddresses: ['https://sync.example.com:53319'],
          hostEnabled: true,
          hostFingerprint: 'FP',
        )..syncId = 1;
        await db.writeTxn(() => db.syncPreferences.put(written));
      } finally {
        await db.close(deleteFromDisk: false);
      }

      final oldDb = await Isar.open(
        [_oldSyncPreferenceSchema],
        directory: dir.path,
        name: 'prefs',
      );
      try {
        final back = await oldDb.syncPreferences.get(1);
        expect(back, isNotNull);
        expect(back!.authToken, 'auth');
        expect(back.autoSyncFrequency, 15);
        expect(back.email, 'user@example.com');
        expect(back.lastSync, 123456);
        expect(back.server, 'https://sync.example.com:53319');
        expect(back.sessionToken, 'session');
        expect(back.since, 42);
        expect(back.syncOn, isTrue);
      } finally {
        await oldDb.close(deleteFromDisk: true);
      }
    },
  );
}
