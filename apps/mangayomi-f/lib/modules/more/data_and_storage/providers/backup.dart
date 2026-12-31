import 'dart:math';

import 'package:bot_toast/bot_toast.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mangayomi/modules/more/data_and_storage/providers/backup_compression.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi_core/services/local_backup_service.dart'
    show writeMangayomiBackupZip;
import 'package:mangayomi_core/utils/constant.dart';
import 'package:mangayomi_core/utils/share.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path/path.dart' as p;

export 'package:mangayomi_core/services/local_backup_service.dart'
    show writeMangayomiBackupZip;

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
