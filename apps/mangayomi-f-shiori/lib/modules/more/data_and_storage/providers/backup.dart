import 'package:material_ui/material_ui.dart';
import 'package:mangayomi_core/eval/model/m_bridge.dart';
import 'package:mangayomi/modules/more/data_and_storage/providers/backup_compression.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi_core/services/local_backup_service.dart'
    show writeMangayomiBackupZip;
import 'package:mangayomi_core/utils/share.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:share_plus/share_plus.dart';
import 'package:path/path.dart' as p;
import 'package:shiori/shiori.dart';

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
      botToast(
        "Backup created!",
        tone: ShioriToastTone.success,
        second: 5,
        actions: [
          // The button used to be hidden on Linux, where share_plus throws on
          // a file. shareOrCopy answers there with the backup's path on the
          // clipboard, which is the thing a Linux user wanted from it anyway.
          ShioriToastAction(l10n.share, () {
            shareOrCopy(
              ShareParams(
                files: [XFile(zipPath)],
                subject: p.basename(zipPath),
                title: l10n.share_backup_file,
                sharePositionOrigin: origin,
              ),
            );
          }),
        ],
      );
    }
  } catch (e) {
    if (context?.mounted ?? false) {
      botToast(
        "Backup failed: $e",
        tone: ShioriToastTone.error,
        second: 7,
        maxLines: 3,
      );
    }
  }
}
