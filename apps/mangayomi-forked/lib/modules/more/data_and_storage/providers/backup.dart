import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:archive/archive_io.dart';
import 'package:bot_toast/bot_toast.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mangayomi_core/models/settings.dart';
import 'package:mangayomi/modules/more/data_and_storage/providers/backup_compression.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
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
import 'package:mangayomi_core/utils/constant.dart';
import 'package:mangayomi_core/utils/platform_utils.dart';
import 'package:mangayomi_core/utils/share.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path/path.dart' as p;
part 'backup.g.dart';

@riverpod
Future<void> doBackUp(
  Ref ref, {
  required List<int> list,
  required String path,
  required BuildContext? context,
}) async {
  final compression = ref.read(backupCompressionLevelProvider);
  final compressionLevel = compression.clamp(0, 9).toInt();
  try {
    final zipPath = await writeMangayomiBackupZip(
      list: list,
      directory: path,
      compressionLevel: compressionLevel,
    );
    if (context != null && context.mounted) {
      // The share button outlives the dialog this context belongs to, so
      // everything it needs is read before the dialog closes.
      final l10n = context.l10n;
      final box = context.findRenderObject() as RenderBox?;
      final origin = box == null
          ? null
          : box.localToGlobal(Offset.zero) & box.size;
      Navigator.pop(context);
      BotToast.showNotification(
        animationDuration: const Duration(milliseconds: 200),
        animationReverseDuration: const Duration(milliseconds: 200),
        duration: const Duration(seconds: 5),
        backButtonBehavior: BackButtonBehavior.none,
        leading: (_) =>
            Image.asset(appIconAssets[Random().nextInt(2)], height: 25),
        title: (_) => const Text(
          "Backup created!",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        // The button used to be hidden on Linux, where share_plus throws on a
        // file. shareOrCopy answers there with the backup's path on the
        // clipboard, which is the thing a Linux user wanted from it anyway.
        trailing: (_) => UnconstrainedBox(
          alignment: Alignment.topLeft,
          child: ElevatedButton(
            onPressed: () {
              shareOrCopy(
                ShareParams(
                  files: [XFile(zipPath)],
                  subject: p.basename(zipPath),
                  title: l10n.share_backup_file,
                  sharePositionOrigin: origin,
                ),
              );
            },
            child: Text(l10n.share),
          ),
        ),
        enableSlideOff: true,
        onlyOne: true,
        crossPage: true,
      );
    }
  } catch (e) {
    if (context?.mounted ?? false) {
      BotToast.showNotification(
        animationDuration: const Duration(milliseconds: 200),
        animationReverseDuration: const Duration(milliseconds: 200),
        duration: const Duration(seconds: 7),
        backButtonBehavior: BackButtonBehavior.none,
        leading: (_) => const Icon(Icons.error, color: Colors.red),
        title: (_) => Text(
          "Backup failed: $e",
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.red,
          ),
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        enableSlideOff: true,
        onlyOne: true,
        crossPage: true,
      );
    }
  }
}

Future<String> writeMangayomiBackupZip({
  required List<int> list,
  required String directory,
  int compressionLevel = 6,
  bool encrypt = true,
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
  final regExp = RegExp(r'[^a-zA-Z0-9 .()\-\s]');
  final name =
      'mangayomi_${DateTime.now().toString().replaceAll(regExp, '_').replaceAll(' ', '_')}';
  final backupFilePath = p.join(directory, "$name.backup.db");
  final file = File(backupFilePath);
  final zipPath = p.join(directory, "$name.backup");
  final zipFile = File(zipPath);
  final zipEncoder = ZipFileEncoder(password: encryptionPassword);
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
