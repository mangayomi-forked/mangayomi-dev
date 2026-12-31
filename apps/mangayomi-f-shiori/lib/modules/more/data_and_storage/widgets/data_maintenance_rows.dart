import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mangayomi_core/eval/model/m_bridge.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi_core/services/data_maintenance.dart';
import 'package:mangayomi_core/utils/error_toast.dart';
import 'package:shiori/shiori.dart';

class DataMaintenanceRows extends ConsumerStatefulWidget {
  const DataMaintenanceRows({super.key});

  @override
  ConsumerState<DataMaintenanceRows> createState() =>
      _DataMaintenanceRowsState();
}

class _DataMaintenanceRowsState extends ConsumerState<DataMaintenanceRows> {
  bool _reindexing = false;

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
    final confirmed = await showShioriConfirm(
      context,
      title: l10n.clear_cookies,
      message: l10n.delete_all_cookies,
      confirmLabel: l10n.clear_cookies,
      destructive: true,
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
    final confirmed = await showShioriConfirm(
      context,
      title: l10n.clear_webview_data,
      confirmLabel: l10n.clear_webview_data,
      destructive: true,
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
    final confirmed = await showShioriConfirm(
      context,
      title: l10n.reset_series_reader_settings,
      message: l10n.reset_series_reader_settings_summary,
      confirmLabel: l10n.reset,
      destructive: true,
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
        ShioriSettingRow(
          icon: Symbols.refresh_rounded,
          title: l10n.reindex_downloads,
          subtitle: l10n.reindex_downloads_summary,
          enabled: !_reindexing,
          trailing: _reindexing ? const ShioriLoading.inline() : null,
          onTap: _reindexing ? null : _reindex,
        ),
        ShioriSettingRow(
          icon: Symbols.cookie_rounded,
          title: l10n.clear_cookies,
          enabled: !_reindexing,
          destructive: true,
          onTap: _reindexing ? null : _clearCookies,
        ),
        ShioriSettingRow(
          icon: Symbols.public_rounded,
          title: l10n.clear_webview_data,
          enabled: !_reindexing,
          destructive: true,
          onTap: _reindexing ? null : _clearWebViewData,
        ),
        ShioriSettingRow(
          icon: Symbols.tune_rounded,
          title: l10n.reset_series_reader_settings,
          subtitle: l10n.reset_series_reader_settings_summary,
          enabled: !_reindexing,
          destructive: true,
          onTap: _reindexing ? null : _resetReaderSettings,
        ),
      ],
    );
  }
}
