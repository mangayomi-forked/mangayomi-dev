import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:mangayomi_core/models/sync_preference.dart';

void main() {
  group('JSON', () {
    test('every field survives a round trip', () {
      final prefs = SyncPreference(
        syncId: 1,
        email: 'user@example.com',
        authToken: 'auth',
        since: 42,
        sessionToken: 'session',
        server: 'https://sync.example.com:53319',
        syncOn: true,
        autoSyncFrequency: 15,
        lastSync: 123456,
        hostAddresses: [
          'https://sync.example.com:53319',
          'https://10.0.0.2:53319',
        ],
        hostEnabled: true,
        hostFingerprint: 'FP',
      );

      final json =
          jsonDecode(jsonEncode(prefs.toJson())) as Map<String, dynamic>;
      final back = SyncPreference.fromJson(json);

      expect(back.syncId, prefs.syncId);
      expect(back.email, prefs.email);
      expect(back.authToken, prefs.authToken);
      expect(back.since, prefs.since);
      expect(back.sessionToken, prefs.sessionToken);
      expect(back.server, prefs.server);
      expect(back.syncOn, prefs.syncOn);
      expect(back.autoSyncFrequency, prefs.autoSyncFrequency);
      expect(back.lastSync, prefs.lastSync);
      expect(back.hostAddresses, prefs.hostAddresses);
      expect(back.hostEnabled, prefs.hostEnabled);
      expect(back.hostFingerprint, prefs.hostFingerprint);
    });

    test('missing host fields fall back to their defaults', () {
      final back = SyncPreference.fromJson({'server': 'https://a:1'});
      expect(back.hostAddresses, isNull);
      expect(back.hostEnabled, isFalse);
      expect(back.hostFingerprint, isNull);
      expect(back.syncOn, isFalse);
      expect(back.autoSyncFrequency, 0);
    });
  });

  group('peerAddresses', () {
    test('puts the server first, then the other host addresses', () {
      final prefs = SyncPreference(
        server: 'https://10.0.0.2:53319',
        hostAddresses: [
          'https://sync.example.com:53319',
          'https://10.0.0.2:53319',
        ],
      );
      expect(prefs.peerAddresses, [
        'https://10.0.0.2:53319',
        'https://sync.example.com:53319',
      ]);
    });

    test('is just the server when there are no host addresses', () {
      expect(SyncPreference(server: 'https://a:1').peerAddresses, [
        'https://a:1',
      ]);
      expect(SyncPreference().peerAddresses, isEmpty);
    });
  });

  group('isConnected', () {
    test('false without a server', () {
      expect(SyncPreference().isConnected, isFalse);
      expect(SyncPreference(authToken: 'auth').isConnected, isFalse);
      expect(SyncPreference(hostFingerprint: 'FP').isConnected, isFalse);
    });

    test('false for a server with only a legacy auth token', () {
      expect(
        SyncPreference(server: 'https://a:1', authToken: 'auth').isConnected,
        isFalse,
      );
      expect(
        SyncPreference(
          server: 'https://a:1',
          email: 'user@example.com',
          authToken: 'auth',
        ).isConnected,
        isFalse,
      );
    });

    test('true for a paired host', () {
      expect(
        SyncPreference(
          server: 'https://a:1',
          hostFingerprint: 'FP',
        ).isConnected,
        isTrue,
      );
      expect(
        SyncPreference(
          server: SyncPreference.thisDeviceHost,
          hostFingerprint: 'FP',
        ).isConnected,
        isTrue,
      );
    });

    test('true for this device as host', () {
      expect(
        SyncPreference(server: SyncPreference.thisDeviceHost).isConnected,
        isTrue,
      );
    });
  });

  group('Isar', () {
    late Directory dir;
    late Isar db;

    setUpAll(() async {
      await Isar.initializeIsarCore(download: true);
    });

    setUp(() async {
      dir = await Directory.systemTemp.createTemp('mangayomi-sync-pref-');
      db = await Isar.open(
        [SyncPreferenceSchema],
        directory: dir.path,
        name: 'prefs',
      );
    });

    tearDown(() async {
      await db.close(deleteFromDisk: true);
      await dir.delete(recursive: true);
    });

    test('the stored layout keeps the existing fields first', () {
      expect(SyncPreferenceSchema.properties.keys.toList(), [
        'authToken',
        'autoSyncFrequency',
        'email',
        'lastSync',
        'server',
        'sessionToken',
        'since',
        'syncOn',
        'hostAddresses',
        'hostEnabled',
        'hostFingerprint',
      ]);
    });

    test('property ids follow the alphabetical name order Isar uses', () {
      final ids = {
        for (final entry in SyncPreferenceSchema.properties.entries)
          entry.key: entry.value.id,
      };
      expect(ids, {
        'authToken': 0,
        'autoSyncFrequency': 1,
        'email': 2,
        'hostAddresses': 3,
        'hostEnabled': 4,
        'hostFingerprint': 5,
        'lastSync': 6,
        'server': 7,
        'sessionToken': 8,
        'since': 9,
        'syncOn': 10,
      });
    });

    test('existing and new fields both survive a round trip', () async {
      final prefs = SyncPreference(
        email: 'user@example.com',
        authToken: 'auth',
        since: 42,
        sessionToken: 'session',
        server: 'https://sync.example.com:53319',
        syncOn: true,
        autoSyncFrequency: 15,
        lastSync: 123456,
        hostAddresses: [
          'https://sync.example.com:53319',
          'https://10.0.0.2:53319',
        ],
        hostEnabled: true,
        hostFingerprint: 'FP',
      )..syncId = 1;
      await db.writeTxn(() => db.syncPreferences.put(prefs));

      final back = await db.syncPreferences.get(1);
      expect(back!.email, 'user@example.com');
      expect(back.authToken, 'auth');
      expect(back.since, 42);
      expect(back.sessionToken, 'session');
      expect(back.server, 'https://sync.example.com:53319');
      expect(back.syncOn, isTrue);
      expect(back.autoSyncFrequency, 15);
      expect(back.lastSync, 123456);
      expect(back.hostAddresses, [
        'https://sync.example.com:53319',
        'https://10.0.0.2:53319',
      ]);
      expect(back.hostEnabled, isTrue);
      expect(back.hostFingerprint, 'FP');
      expect(back.isConnected, isTrue);
    });

    test('new fields default when absent', () async {
      await db.writeTxn(
        () => db.syncPreferences.put(SyncPreference()..syncId = 2),
      );

      final back = await db.syncPreferences.get(2);
      expect(back!.hostAddresses, isNull);
      expect(back.hostEnabled, isFalse);
      expect(back.hostFingerprint, isNull);
      expect(back.isConnected, isFalse);
    });
  });
}
