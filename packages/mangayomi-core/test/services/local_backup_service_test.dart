import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mangayomi_core/services/local_backup_service.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory directory;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('local_backup_service');
  });

  tearDown(() {
    if (directory.existsSync()) directory.deleteSync(recursive: true);
  });

  File writeAuto(String name, {String content = 'x'}) {
    return File(p.join(directory.path, name))
      ..createSync(recursive: true)
      ..writeAsStringSync(content);
  }

  test('auto backup names are distinguishable and sortable', () {
    final time = DateTime(2026, 12, 31, 11, 40, 5);
    expect(autoBackupFileName(time), 'mangayomi_auto_20261231_114005.backup');
    expect(
      autoBackupFileName(time, collisionIndex: 2),
      'mangayomi_auto_20261231_114005_2.backup',
    );
    expect(
      isAutoBackupFileName('mangayomi_2026-12-31_11_40_05.backup'),
      isFalse,
    );
  });

  test(
    'lists only auto backups newest first with timestamp fallback',
    () async {
      writeAuto('mangayomi_auto_20260101_000000.backup');
      writeAuto('mangayomi_auto_20260102_000000.backup');
      writeAuto('mangayomi_2026-12-31_11_40_05.backup');
      writeAuto('pre_import_safety.backup');

      final entries = await LocalBackupService.listAutoBackups(
        directory: directory,
      );
      expect(entries.map((e) => e.name), [
        'mangayomi_auto_20260102_000000.backup',
        'mangayomi_auto_20260101_000000.backup',
      ]);
      expect(entries.first.sizeBytes, 1);
      expect(entries.first.createdAt, DateTime(2026, 1, 2));
    },
  );

  test('prunes only auto backups, keeping newest N', () async {
    writeAuto('mangayomi_auto_20260101_000000.backup');
    writeAuto('mangayomi_auto_20260102_000000.backup');
    writeAuto('mangayomi_auto_20260103_000000.backup');
    final manual = writeAuto('mangayomi_manual.backup');

    final result = await LocalBackupService.pruneAutoBackups(
      keep: 2,
      directory: directory,
    );
    expect(result.errors, isEmpty);
    expect(result.deletedPaths, hasLength(1));
    final names = directory.listSync().map((e) => p.basename(e.path)).toSet();
    expect(names, {
      'mangayomi_auto_20260102_000000.backup',
      'mangayomi_auto_20260103_000000.backup',
      'mangayomi_manual.backup',
    });
    expect(manual.existsSync(), isTrue);
  });

  test('prune keep <= 0 deletes nothing', () async {
    writeAuto('mangayomi_auto_20260101_000000.backup');
    writeAuto('mangayomi_auto_20260102_000000.backup');
    final result = await LocalBackupService.pruneAutoBackups(
      keep: 0,
      directory: directory,
    );
    expect(result.deletedPaths, isEmpty);
    expect(directory.listSync(), hasLength(2));
  });

  test('delete guards directory and auto prefix', () async {
    final auto = writeAuto('mangayomi_auto_20260101_000000.backup');
    final manual = writeAuto('mangayomi_manual.backup');
    await LocalBackupService.deleteAutoBackup(
      path: auto.path,
      directory: directory,
    );
    expect(auto.existsSync(), isFalse);
    await expectLater(
      LocalBackupService.deleteAutoBackup(
        path: manual.path,
        directory: directory,
      ),
      throwsArgumentError,
    );
    expect(manual.existsSync(), isTrue);
  });

  test('copy never overwrites an existing file', () async {
    final source = writeAuto('mangayomi_auto_20260101_000000.backup');
    final destination = Directory.systemTemp.createTempSync('backup_dest');
    addTearDown(() {
      if (destination.existsSync()) destination.deleteSync(recursive: true);
    });
    File(p.join(destination.path, p.basename(source.path)))
      ..createSync()
      ..writeAsStringSync('old');
    final copied = await LocalBackupService.copyBackupToDirectory(
      sourcePath: source.path,
      destinationDirectory: destination.path,
    );
    expect(p.basename(copied), 'mangayomi_auto_20260101_000000_1.backup');
    expect(File(copied).readAsStringSync(), 'x');
    expect(
      File(p.join(destination.path, 'mangayomi_auto_20260101_000000.backup'))
          .readAsStringSync(),
      'old',
    );
  });
}
