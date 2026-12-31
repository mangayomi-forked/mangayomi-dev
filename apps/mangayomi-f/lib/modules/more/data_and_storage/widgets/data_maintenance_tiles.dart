import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mangayomi/modules/more/widgets/dialog_actions.dart';
import 'package:mangayomi_core/eval/model/m_bridge.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi_core/services/data_maintenance.dart';
import 'package:mangayomi_core/utils/error_toast.dart';
import 'package:mangayomi_core/utils/extensions/build_context_extensions.dart';

class DataMaintenanceTiles extends ConsumerStatefulWidget {
  const DataMaintenanceTiles({super.key});

  @override
  ConsumerState<DataMaintenanceTiles> createState() =>
      _DataMaintenanceTilesState();
}

class _DataMaintenanceTilesState extends ConsumerState<DataMaintenanceTiles> {
  bool _reindexing = false;

  Future<bool> _confirm(
    BuildContext context, {
    required String title,
    String? message,
    required String confirmLabel,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(title),
          content: message == null ? null : Text(message),
          actions: dialogCancelConfirmActions(
            dialogContext: dialogContext,
            confirmLabel: confirmLabel,
            confirmColor: Colors.red,
          ),
        );
      },
    );
    return confirmed == true;
  }

  Future<void> _reindex() async {
    if (_reindexing) return;
    setState(() => _reindexing = true);
    try {
      await reindexDownloads();
      if (!mounted) return;
      botToast(context.l10n.reindex_downloads_done);
    } catch (error, stack) {
      if (!mounted) return;
      toastError(error, stack: stack, source: 'reindex_downloads');
    } finally {
      if (mounted) setState(() => _reindexing = false);
    }
  }

  Future<void> _clearCookies() async {
    final l10n = context.l10n;
    final confirmed = await _confirm(
      context,
      title: l10n.clear_cookies,
      message: l10n.delete_all_cookies,
      confirmLabel: l10n.clear_cookies,
    );
    if (!confirmed || !mounted) return;
    try {
      await clearAllCookies();
      if (!mounted) return;
      botToast(l10n.cookies_cleared);
    } catch (error, stack) {
      if (!mounted) return;
      toastError(error, stack: stack, source: 'clear_cookies');
    }
  }

  Future<void> _clearWebViewData() async {
    final l10n = context.l10n;
    if (!supportsClearWebViewData) {
      botToast(l10n.clear_webview_data_unsupported);
      return;
    }
    final confirmed = await _confirm(
      context,
      title: l10n.clear_webview_data,
      confirmLabel: l10n.clear_webview_data,
    );
    if (!confirmed || !mounted) return;
    try {
      final supported = await clearWebViewData();
      if (!mounted) return;
      botToast(
        supported
            ? l10n.webview_data_cleared
            : l10n.clear_webview_data_unsupported,
      );
    } catch (error, stack) {
      if (!mounted) return;
      toastError(error, stack: stack, source: 'clear_webview_data');
    }
  }

  Future<void> _resetReaderSettings() async {
    final l10n = context.l10n;
    final confirmed = await _confirm(
      context,
      title: l10n.reset_series_reader_settings,
      message: l10n.reset_series_reader_settings_summary,
      confirmLabel: l10n.reset,
    );
    if (!confirmed || !mounted) return;
    try {
      await resetSeriesReaderSettings();
      if (!mounted) return;
      botToast(l10n.reset_series_reader_settings_done);
    } catch (error, stack) {
      if (!mounted) return;
      toastError(error, stack: stack, source: 'reset_series_reader_settings');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(
          enabled: !_reindexing,
          leading: const Icon(Icons.refresh_rounded),
          title: Text(l10n.reindex_downloads),
          subtitle: Text(
            l10n.reindex_downloads_summary,
            style: TextStyle(fontSize: 11, color: context.secondaryColor),
          ),
          trailing: _reindexing
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : null,
          onTap: _reindexing ? null : _reindex,
        ),
        ListTile(
          enabled: !_reindexing,
          leading: const Icon(Icons.cookie_rounded, color: Colors.red),
          title: Text(
            l10n.clear_cookies,
            style: const TextStyle(color: Colors.red),
          ),
          onTap: _reindexing ? null : _clearCookies,
        ),
        ListTile(
          enabled: !_reindexing,
          leading: const Icon(Icons.public, color: Colors.red),
          title: Text(
            l10n.clear_webview_data,
            style: const TextStyle(color: Colors.red),
          ),
          onTap: _reindexing ? null : _clearWebViewData,
        ),
        ListTile(
          enabled: !_reindexing,
          leading: const Icon(Icons.tune_rounded, color: Colors.red),
          title: Text(
            l10n.reset_series_reader_settings,
            style: const TextStyle(color: Colors.red),
          ),
          subtitle: Text(
            l10n.reset_series_reader_settings_summary,
            style: TextStyle(fontSize: 11, color: context.secondaryColor),
          ),
          onTap: _reindexing ? null : _resetReaderSettings,
        ),
      ],
    );
  }
}
