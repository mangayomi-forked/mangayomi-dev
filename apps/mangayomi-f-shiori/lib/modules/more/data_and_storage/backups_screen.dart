import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mangayomi_core/eval/model/m_bridge.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi_core/services/local_backup_service.dart';
import 'package:mangayomi_core/utils/error_toast.dart';
import 'package:mangayomi_core/utils/extensions/others.dart';
import 'package:mangayomi_core/utils/file_picker_directory.dart';
import 'package:mangayomi/modules/more/data_and_storage/widgets/unified_restore.dart';
import 'package:shiori/shiori.dart';

/// The automatic backups kept on this device, newest first, with restore,
/// save-a-copy and delete.
class BackupsScreen extends ConsumerStatefulWidget {
  const BackupsScreen({super.key});

  @override
  ConsumerState<BackupsScreen> createState() => _BackupsScreenState();
}

class _BackupsScreenState extends ConsumerState<BackupsScreen> {
  @override
  void initState() {
    super.initState();
    // The folder may have changed since the list was last read (from the
    // settings screen, a manual backup, or another app session).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(autoBackupsProvider.notifier).refresh();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final backups = ref.watch(autoBackupsProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.backups),
        actions: [
          IconButton(
            tooltip: l10n.refresh,
            icon: const Icon(Symbols.refresh_rounded),
            onPressed: () => ref.read(autoBackupsProvider.notifier).refresh(),
          ),
        ],
      ),
      body: backups.when(
        loading: () => const Center(child: ShioriLoading()),
        error: (_, _) => ShioriEmptyState(
          icon: Symbols.error_rounded,
          title: l10n.backup_list_failed,
          actionLabel: l10n.retry,
          onAction: () => ref.read(autoBackupsProvider.notifier).refresh(),
        ),
        data: (entries) {
          if (entries.isEmpty) {
            return ShioriEmptyState(
              icon: Symbols.settings_backup_restore_rounded,
              title: l10n.backups_empty,
            );
          }
          final sorted = [...entries]
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
          return ListView.separated(
            padding: const EdgeInsets.only(bottom: ShioriSpace.s24),
            itemCount: sorted.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final entry = sorted[index];
              return ShioriListRow(
                leading: const Icon(Symbols.settings_backup_restore_rounded),
                title: _formatDate(context, entry.createdAt),
                subtitle: entry.sizeBytes.formattedFileSize(),
                trailing: ShioriMenuButton(
                  tooltip: MaterialLocalizations.of(context).moreButtonTooltip,
                  items: [
                    ShioriMenuItem(
                      label: l10n.restore,
                      icon: Symbols.restore_rounded,
                      onSelected: () => _restore(entry),
                    ),
                    if (!Platform.isIOS)
                      ShioriMenuItem(
                        label: l10n.backup_save_copy,
                        icon: Symbols.save_rounded,
                        onSelected: () => _saveCopy(entry),
                      ),
                    null,
                    ShioriMenuItem(
                      label: l10n.delete,
                      icon: Symbols.delete_rounded,
                      destructive: true,
                      onSelected: () => _delete(entry),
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

  String _formatDate(BuildContext context, DateTime time) {
    final locale = currentLocale(context).toLanguageTag();
    return DateFormat.yMMMd(locale).add_Hm().format(time);
  }

  Future<void> _restore(AutoBackupEntry entry) async {
    await performRestoreFromPath(context, ref, entry.path);
    if (!mounted) return;
    await ref.read(autoBackupsProvider.notifier).refresh();
  }

  Future<void> _saveCopy(AutoBackupEntry entry) async {
    final l10n = context.l10n;
    final destination = await pickDirectoryPath(
      linuxOptions: const LinuxOptions(lockParentWindow: true),
    );
    if (destination == null || !mounted) return;
    try {
      await LocalBackupService.copyBackupToDirectory(
        sourcePath: entry.path,
        destinationDirectory: destination,
      );
      if (!mounted) return;
      botToast(
        l10n.backup_save_copy_done,
        tone: ShioriToastTone.success,
        second: 4,
      );
    } catch (e, s) {
      recordError(e, stack: s, source: 'backup_save_copy');
      if (!mounted) return;
      botToast(
        l10n.backup_save_copy_failed,
        tone: ShioriToastTone.error,
        second: 7,
        maxLines: 3,
      );
    }
  }

  Future<void> _delete(AutoBackupEntry entry) async {
    final l10n = context.l10n;
    final confirmed = await showShioriConfirm(
      context,
      title: l10n.backup_delete_title,
      message: entry.name,
      confirmLabel: l10n.delete,
      destructive: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await ref.read(autoBackupsProvider.notifier).deleteBackup(entry.path);
    } catch (e, s) {
      recordError(e, stack: s, source: 'backup_delete');
      if (!mounted) return;
      botToast(
        l10n.backup_delete_failed,
        tone: ShioriToastTone.error,
        second: 7,
        maxLines: 3,
      );
      // If the file was already gone, or another error left the list stale,
      // reread it so the row matches what is still on disk.
      await ref.read(autoBackupsProvider.notifier).refresh();
    }
  }
}
