import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi/modules/more/data_and_storage/widgets/unified_restore.dart';
import 'package:mangayomi/modules/more/widgets/dialog_actions.dart';
import 'package:mangayomi_core/eval/model/m_bridge.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi_core/services/local_backup_service.dart';
import 'package:mangayomi_core/utils/error_toast.dart';
import 'package:mangayomi_core/utils/extensions/build_context_extensions.dart';
import 'package:mangayomi_core/utils/file_picker_directory.dart';
import 'package:mangayomi_core/utils/share.dart';
import 'package:share_plus/share_plus.dart';

enum _BackupAction { restore, saveCopy, delete }

class BackupsScreen extends ConsumerWidget {
  const BackupsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = l10nLocalizations(context)!;
    final backups = ref.watch(autoBackupsProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.backups),
        actions: [
          IconButton(
            tooltip: l10n.refresh,
            onPressed: () => ref.read(autoBackupsProvider.notifier).refresh(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: backups.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.error_outline_rounded,
                  size: 48,
                  color: Theme.of(context).hintColor,
                ),
                const SizedBox(height: 12),
                Text(l10n.backup_list_failed, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () =>
                      ref.read(autoBackupsProvider.notifier).refresh(),
                  child: Text(l10n.retry),
                ),
              ],
            ),
          ),
        ),
        data: (entries) {
          if (entries.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  l10n.backups_empty,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.secondaryColor),
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: entries.length,
            itemBuilder: (context, index) {
              final entry = entries[index];
              return ListTile(
                title: Text(_formatDateTime(entry.createdAt)),
                subtitle: Text(
                  _formatSize(entry.sizeBytes),
                  style: TextStyle(fontSize: 11, color: context.secondaryColor),
                ),
                trailing: PopupMenuButton<_BackupAction>(
                  onSelected: (action) =>
                      _handleAction(context, ref, entry, action),
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: _BackupAction.restore,
                      child: Text(l10n.restore),
                    ),
                    PopupMenuItem(
                      value: _BackupAction.saveCopy,
                      child: Text(l10n.backup_save_copy),
                    ),
                    PopupMenuItem(
                      value: _BackupAction.delete,
                      child: Text(
                        l10n.delete,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

Future<void> _handleAction(
  BuildContext context,
  WidgetRef ref,
  AutoBackupEntry entry,
  _BackupAction action,
) async {
  switch (action) {
    case _BackupAction.restore:
      final restored = await performRestore(context, ref, path: entry.path);
      if (restored) {
        await ref.read(autoBackupsProvider.notifier).refresh();
      }
    case _BackupAction.saveCopy:
      await _saveCopy(context, entry);
    case _BackupAction.delete:
      await _deleteBackup(context, ref, entry);
  }
}

Future<void> _saveCopy(BuildContext context, AutoBackupEntry entry) async {
  final l10n = l10nLocalizations(context)!;
  if (Platform.isIOS) {
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;
    try {
      await shareOrCopy(
        ShareParams(
          files: [XFile(entry.path)],
          subject: entry.name,
          title: l10n.share_backup_file,
          sharePositionOrigin: origin,
        ),
      );
    } catch (e, s) {
      toastError(
        e,
        stack: s,
        source: 'auto_backup_save_copy',
        message: l10n.backup_save_copy_failed,
      );
    }
    return;
  }
  final destination = await pickDirectoryPath(
    linuxOptions: const LinuxOptions(lockParentWindow: true),
  );
  if (destination == null) return;
  try {
    await LocalBackupService.copyBackupToDirectory(
      sourcePath: entry.path,
      destinationDirectory: destination,
    );
    botToast(l10n.backup_save_copy_done);
  } catch (e, s) {
    toastError(
      e,
      stack: s,
      source: 'auto_backup_save_copy',
      message: l10n.backup_save_copy_failed,
    );
  }
}

Future<void> _deleteBackup(
  BuildContext context,
  WidgetRef ref,
  AutoBackupEntry entry,
) async {
  final l10n = l10nLocalizations(context)!;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        title: Text(l10n.backup_delete_title),
        actions: dialogCancelConfirmActions(
          dialogContext: dialogContext,
          confirmLabel: l10n.delete,
          confirmColor: Colors.red,
        ),
      );
    },
  );
  if (confirmed != true) return;
  try {
    await ref.read(autoBackupsProvider.notifier).deleteBackup(entry.path);
  } catch (e, s) {
    // A file already gone from disk still needs the list refreshed.
    await ref.read(autoBackupsProvider.notifier).refresh();
    toastError(
      e,
      stack: s,
      source: 'auto_backup_delete',
      message: l10n.backup_delete_failed,
    );
  }
}

String _formatDateTime(DateTime time) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${time.year}-${two(time.month)}-${two(time.day)} '
      '${two(time.hour)}:${two(time.minute)}';
}

String _formatSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  const units = ['KB', 'MB', 'GB', 'TB'];
  var value = bytes / 1024;
  var unit = 0;
  while (value >= 1024 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  final digits = value >= 100 ? 0 : 1;
  return '${value.toStringAsFixed(digits)} ${units[unit]}';
}
