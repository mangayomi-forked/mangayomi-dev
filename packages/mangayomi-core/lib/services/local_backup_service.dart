import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi_core/models/settings.dart';
import 'package:mangayomi_core/providers/storage_provider.dart';
import 'package:mangayomi_core/repositories/category_repository.dart';
import 'package:mangayomi_core/repositories/chapter_repository.dart';
import 'package:mangayomi_core/repositories/custom_button_repository.dart';
import 'package:mangayomi_core/repositories/download_repository.dart';
import 'package:mangayomi_core/repositories/history_repository.dart';
import 'package:mangayomi_core/repositories/manga_repository.dart';
import 'package:mangayomi_core/repositories/settings_repository.dart';
import 'package:mangayomi_core/repositories/source_preference_repository.dart';
import 'package:mangayomi_core/repositories/source_repository.dart';
import 'package:mangayomi_core/repositories/track_repository.dart';
import 'package:mangayomi_core/repositories/update_repository.dart';
import 'package:mangayomi_core/services/backup_password_storage.dart';
import 'package:mangayomi_core/utils/error_toast.dart';
import 'package:mangayomi_core/utils/platform_utils.dart';
import 'package:path/path.dart' as p;

/// Prefix used by automatic backups. Manual backups keep the old
/// `mangayomi_<timestamp>.backup` naming and are never matched by it.
const String autoBackupPrefix = 'mangayomi_auto_';
const String backupFileExtension = '.backup';

final RegExp _autoBackupNamePattern = RegExp(
  r'^mangayomi_auto_(\d{8})_(\d{6})(?:_(\d+))?\.backup$',
);

String formatAutoBackupTimestamp(DateTime time) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${time.year.toString().padLeft(4, '0')}'
      '${two(time.month)}${two(time.day)}_'
      '${two(time.hour)}${two(time.minute)}${two(time.second)}';
}

String autoBackupFileName(DateTime time, {int collisionIndex = 0}) {
  final suffix = collisionIndex > 0 ? '_$collisionIndex' : '';
  return '$autoBackupPrefix${formatAutoBackupTimestamp(time)}$suffix'
      '$backupFileExtension';
}

bool isAutoBackupFileName(String name) => _autoBackupNamePattern.hasMatch(name);

DateTime? _parseAutoBackupTimestamp(String name) {
  final match = _autoBackupNamePattern.firstMatch(name);
  if (match == null) return null;
  final date = match.group(1)!;
  final time = match.group(2)!;
  try {
    return DateTime(
      int.parse(date.substring(0, 4)),
      int.parse(date.substring(4, 6)),
      int.parse(date.substring(6, 8)),
      int.parse(time.substring(0, 2)),
      int.parse(time.substring(2, 4)),
      int.parse(time.substring(4, 6)),
    );
  } catch (_) {
    return null;
  }
}

Future<String> _uniqueAutoBackupPath(String directory, DateTime time) async {
  var collisionIndex = 0;
  while (true) {
    final candidate = p.join(
      directory,
      autoBackupFileName(time, collisionIndex: collisionIndex),
    );
    if (!await File(candidate).exists()) return candidate;
    collisionIndex++;
  }
}

class AutoBackupEntry {
  const AutoBackupEntry({
    required this.path,
    required this.name,
    required this.sizeBytes,
    required this.createdAt,
  });

  final String path;
  final String name;
  final int sizeBytes;
  final DateTime createdAt;
}

class AutoBackupPruneResult {
  const AutoBackupPruneResult({
    required this.deletedPaths,
    required this.errors,
  });

  final List<String> deletedPaths;
  final List<Object> errors;
}

class LocalBackupService {
  const LocalBackupService._();

  /// Resolves the automatic-backup directory the same way the apps' automatic
  /// backup settings already do: the app documents backup folder on iOS and
  /// the configured location (or the default `Mangayomi/backup` directory)
  /// everywhere else.
  static Future<Directory> resolveAutoBackupDirectory({
    bool create = false,
  }) async {
    final storageProvider = StorageProvider();
    if (Platform.isIOS) {
      final directory = await storageProvider.getIosBackupDirectory();
      return directory!;
    }
    final backupLocation =
        settingsRepository.currentOrNull?.autoBackupLocation ?? '';
    Directory directory;
    if (backupLocation.isNotEmpty) {
      directory = Directory(backupLocation);
    } else {
      final defaultDirectory = await storageProvider.getDefaultDirectory();
      directory = Directory(p.join(defaultDirectory!.path, 'backup'));
    }
    if (create) {
      await storageProvider.createDirectorySafely(directory.path);
    }
    return directory;
  }

  static Future<List<AutoBackupEntry>> listAutoBackups({
    Directory? directory,
  }) async {
    final dir = directory ?? await resolveAutoBackupDirectory();
    if (!await dir.exists()) return const [];
    final entries = <AutoBackupEntry>[];
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is! File) continue;
      final name = p.basename(entity.path);
      if (!isAutoBackupFileName(name)) continue;
      final stat = await entity.stat();
      final createdAt =
          _parseAutoBackupTimestamp(name) ?? stat.modified.toLocal();
      entries.add(
        AutoBackupEntry(
          path: entity.path,
          name: name,
          sizeBytes: stat.size,
          createdAt: createdAt,
        ),
      );
    }
    entries.sort((a, b) {
      final byTime = b.createdAt.compareTo(a.createdAt);
      return byTime != 0 ? byTime : b.name.compareTo(a.name);
    });
    return entries;
  }

  static Future<String> createAutoBackup({
    required List<int> list,
    required String directory,
    int compressionLevel = 6,
    bool encrypt = true,
  }) {
    return writeMangayomiBackupZip(
      list: list,
      directory: directory,
      compressionLevel: compressionLevel,
      encrypt: encrypt,
      autoBackup: true,
    );
  }

  static Future<AutoBackupPruneResult> pruneAutoBackups({
    required int keep,
    Directory? directory,
  }) async {
    if (keep <= 0) {
      return const AutoBackupPruneResult(deletedPaths: [], errors: []);
    }
    final deletedPaths = <String>[];
    final errors = <Object>[];
    List<AutoBackupEntry> entries;
    try {
      entries = await listAutoBackups(directory: directory);
    } catch (e, st) {
      recordError(e, stack: st, source: 'auto_backup_prune');
      return AutoBackupPruneResult(deletedPaths: deletedPaths, errors: [e]);
    }
    if (entries.length <= keep) {
      return AutoBackupPruneResult(deletedPaths: deletedPaths, errors: errors);
    }
    for (final entry in entries.skip(keep)) {
      try {
        final file = File(entry.path);
        if (await file.exists()) await file.delete();
        deletedPaths.add(entry.path);
      } catch (e, st) {
        recordError(e, stack: st, source: 'auto_backup_prune');
        errors.add(e);
      }
    }
    return AutoBackupPruneResult(deletedPaths: deletedPaths, errors: errors);
  }

  static Future<void> deleteAutoBackup({
    required String path,
    Directory? directory,
  }) async {
    final dir = directory ?? await resolveAutoBackupDirectory();
    final dirPath = p.normalize(p.absolute(dir.path));
    final filePath = p.normalize(p.absolute(path));
    final name = p.basename(filePath);
    if (!p.equals(p.dirname(filePath), dirPath) ||
        !isAutoBackupFileName(name)) {
      throw ArgumentError.value(
        path,
        'path',
        'Not an automatic backup in the backup directory',
      );
    }
    final file = File(filePath);
    if (!await file.exists()) {
      throw FileSystemException('Backup not found', filePath);
    }
    await file.delete();
  }

  static Future<String> copyBackupToDirectory({
    required String sourcePath,
    required String destinationDirectory,
  }) async {
    final destinationDir = Directory(destinationDirectory);
    await destinationDir.create(recursive: true);
    final baseName = p.basename(sourcePath);
    final extension = p.extension(baseName);
    final stem = p.basenameWithoutExtension(baseName);
    var candidate = p.join(destinationDir.path, baseName);
    var index = 1;
    while (await File(candidate).exists()) {
      candidate = p.join(destinationDir.path, '${stem}_$index$extension');
      index++;
    }
    final copied = await File(sourcePath).copy(candidate);
    return copied.path;
  }
}

/// The automatic backups in the resolved backup directory, newest first.
final autoBackupsProvider =
    AsyncNotifierProvider<AutoBackupsNotifier, List<AutoBackupEntry>>(
      AutoBackupsNotifier.new,
    );

class AutoBackupsNotifier extends AsyncNotifier<List<AutoBackupEntry>> {
  @override
  Future<List<AutoBackupEntry>> build() => LocalBackupService.listAutoBackups();

  Future<void> refresh() async {
    state = await AsyncValue.guard(LocalBackupService.listAutoBackups);
  }

  Future<void> deleteBackup(String path) async {
    await LocalBackupService.deleteAutoBackup(path: path);
    await refresh();
  }

  Future<void> prune(int keep) async {
    await LocalBackupService.pruneAutoBackups(keep: keep);
    await refresh();
  }
}

Future<String> writeMangayomiBackupZip({
  required List<int> list,
  required String directory,
  int compressionLevel = 6,
  bool encrypt = true,
  bool autoBackup = false,
  @visibleForTesting
  ZipFileEncoder Function({String? password})? zipEncoderFactory,
}) async {
  Map<String, dynamic> datas = {};
  datas.addAll({"version": "2"});
  if (list.contains(0)) {
    final res = mangaRepository.getFavorites().map((e) => e.toJson()).toList();
    datas.addAll({"manga": res});
  }
  if (list.contains(1)) {
    final res = categoryRepository.getAll().map((e) => e.toJson()).toList();
    datas.addAll({"categories": res});
  }
  if (list.contains(2)) {
    final res = chapterRepository.getAll().map((e) => e.toJson()).toList();
    datas.addAll({"chapters": res});
    final res_ = downloadRepository.getAll().map((e) => e.toJson()).toList();
    datas.addAll({"downloads": res_});
  }
  if (list.contains(3)) {
    final res = trackRepository.getAll().map((e) => e.toJson()).toList();
    datas.addAll({"tracks": res});
  }
  if (list.contains(4)) {
    final res = historyRepository.getAll().map((e) => e.toJson()).toList();
    datas.addAll({"history": res});
  }
  if (list.contains(5)) {
    final res = updateRepository.getAll().map((e) => e.toJson()).toList();
    datas.addAll({"updates": res});
  }
  if (list.contains(6)) {
    final res = settingsRepository.getAll().map((e) => e.toJson()).toList();
    datas.addAll({"settings": res});
  } else {
    final setting = Settings()..themeIsDark = isTv;
    datas.addAll({
      "settings": [setting.toJson()],
    });
  }
  if (list.contains(7)) {
    final res = sourcePreferenceRepository
        .getAll()
        .map((e) => e.toJson())
        .toList();
    datas.addAll({"extensions_preferences": res});
  }
  if (list.contains(8)) {
    final res_ = trackRepository
        .getAllPreferences()
        .map((e) => e.toJson())
        .toList();
    datas.addAll({"trackPreferences": res_});
  }
  if (list.contains(9)) {
    final res = sourceRepository.getAll().map((e) => e.toJson()).toList();
    datas.addAll({"extensions": res});
  }
  if (list.contains(10)) {
    final res = customButtonRepository.getAll().map((e) => e.toJson()).toList();
    datas.addAll({"customButtons": res});
  }
  String? encryptionPassword;
  if (encrypt &&
      (settingsRepository.currentOrNull?.backupEncryptionEnabled ?? false)) {
    encryptionPassword = await BackupPasswordStorage.get();
    if (encryptionPassword == null) {
      throw Exception(
        'Backup encryption is enabled but no password is set. '
        'Re-enter it in Data and Storage settings.',
      );
    }
    datas.addAll({"backupEncryptionPassword": encryptionPassword});
  }
  final now = DateTime.now();
  final String name;
  if (autoBackup) {
    final fullPath = await _uniqueAutoBackupPath(directory, now);
    name = p.basenameWithoutExtension(fullPath);
  } else {
    final regExp = RegExp(r'[^a-zA-Z0-9 .()\-\s]');
    name =
        'mangayomi_${now.toString().replaceAll(regExp, '_').replaceAll(' ', '_')}';
  }
  final backupFilePath = p.join(directory, "$name.backup.db");
  final file = File(backupFilePath);
  final zipPath = p.join(directory, "$name$backupFileExtension");
  final zipFile = File(zipPath);
  final zipEncoder = zipEncoderFactory != null
      ? zipEncoderFactory(password: encryptionPassword)
      : ZipFileEncoder(password: encryptionPassword);
  var encoderOpened = false;
  var completed = false;

  try {
    await file.writeAsString(jsonEncode(datas));
    zipEncoder.create(zipPath, level: compressionLevel);
    encoderOpened = true;
    await zipEncoder.addFile(file);
    try {
      await zipEncoder.close();
    } finally {
      encoderOpened = false;
    }
    completed = true;
  } finally {
    if (encoderOpened) {
      try {
        await zipEncoder.close();
      } catch (e, st) {
        recordError(e, stack: st, source: 'backup cleanup');
      }
    }
    if (!completed) {
      try {
        if (await zipFile.exists()) await zipFile.delete();
      } catch (e, st) {
        recordError(e, stack: st, source: 'backup cleanup');
      }
    }
    try {
      if (await file.exists()) await file.delete();
    } catch (e, st) {
      recordError(e, stack: st, source: 'backup cleanup');
    }
  }
  return zipPath;
}
