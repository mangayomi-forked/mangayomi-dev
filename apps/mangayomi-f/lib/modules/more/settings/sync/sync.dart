import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:mangayomi_core/utils/platform_utils.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi_core/repositories/sync_preference_repository.dart';
import 'package:mangayomi/modules/more/settings/appearance/appearance_screen.dart'
    show SettingsSection;
import 'package:mangayomi_core/modules/more/settings/sync/providers/sync_connection_status_provider.dart';
import 'package:mangayomi_core/modules/more/settings/sync/providers/sync_progress_provider.dart';
import 'package:mangayomi_core/modules/more/settings/sync/providers/sync_providers.dart';
import 'package:mangayomi_core/utils/date.dart';
import 'package:mangayomi_core/models/sync_preference.dart';
import 'package:mangayomi/modules/more/settings/sync/device_sync/join_host.dart';
import 'package:mangayomi_core/eval/model/m_bridge.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi_core/services/external_browser.dart';
import 'package:mangayomi_core/services/sync/sync_server_link.dart';
import 'package:mangayomi_core/services/sync_server.dart';
import 'package:mangayomi_core/utils/extensions/build_context_extensions.dart';
import 'package:super_sliver_list/super_sliver_list.dart';

class SyncScreen extends ConsumerWidget {
  const SyncScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = l10nLocalizations(context)!;
    final autoSyncOptions = {
      l10n.sync_auto_off: 0,
      l10n.sync_auto_5_minutes: 300,
      l10n.sync_auto_10_minutes: 600,
      l10n.sync_auto_30_minutes: 1800,
      l10n.sync_auto_1_hour: 3600,
      l10n.sync_auto_3_hours: 10800,
      l10n.sync_auto_6_hours: 21600,
      l10n.sync_auto_12_hours: 43200,
    };
    return Scaffold(
      appBar: AppBar(title: Text(l10n.syncing)),
      body: SingleChildScrollView(
        padding: pageInsets(context),
        child: StreamBuilder(
          stream: syncPreferenceRepository.watchAllWithSyncId(),
          builder: (context, snapshot) {
            SyncPreference syncPreference = snapshot.data?.isNotEmpty ?? false
                ? snapshot.data?.first ?? SyncPreference()
                : SyncPreference();
            final bool connectedHost = syncPreference.isConnected;
            final bool withHost =
                syncPreference.hostFingerprint != null ||
                syncPreference.server == SyncPreference.thisDeviceHost;
            final connectionStatus = ref.watch(
              syncConnectionStateProvider(syncId: 1),
            );
            final bool connected =
                connectionStatus == SyncConnectionStatus.connected;
            final progress = ref.watch(syncProgressProvider(syncId: 1));
            final enabled =
                syncPreference.syncOn && connected && !progress.active;
            return Column(
              children: [
                SettingsSection(
                  title: l10n.services,
                  children: [
                    ListTile(
                      leading: const Icon(Icons.devices),
                      title: Text(l10n.device_sync),
                      subtitle: Text(
                        withHost
                            ? syncTargetLabel(context, syncPreference)
                            : l10n.device_sync_summary,
                        style: TextStyle(
                          fontSize: 11,
                          color: context.secondaryColor,
                        ),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/deviceSync'),
                    ),
                    ListTile(
                      leading: const Icon(Icons.dns_outlined),
                      title: Text(l10n.device_sync_server_title),
                      subtitle: Text(
                        l10n.device_sync_server_summary,
                        style: TextStyle(
                          fontSize: 11,
                          color: context.secondaryColor,
                        ),
                      ),
                      trailing: const Icon(Icons.open_in_new),
                      onTap: () => _openSyncServerPage(context),
                    ),
                    if (connectedHost)
                      _connectionStatusTile(context, ref, connectionStatus),
                  ],
                ),
                SettingsSection(
                  title: l10n.sync_section_general,
                  children: [
                    SwitchListTile(
                      secondary: const Icon(Icons.sync),
                      value: syncPreference.syncOn,
                      title: Text(l10n.sync_on),
                      onChanged: !connectedHost
                          ? null
                          : (value) async {
                              final notifier = ref.read(
                                synchingProvider(syncId: 1).notifier,
                              );
                              await notifier.setSyncOn(value);
                              if (!value) {
                                await notifier.setAutoSyncFrequency(0);
                              }
                            },
                    ),
                    ListTile(
                      leading: const Icon(Icons.schedule),
                      enabled: syncPreference.syncOn,
                      onTap: () => _showAutoSyncDialog(
                        context,
                        ref,
                        syncPreference,
                        autoSyncOptions,
                      ),
                      title: Text(l10n.sync_auto),
                      subtitle: Text(
                        autoSyncOptions.entries
                            .where(
                              (o) =>
                                  o.value == syncPreference.autoSyncFrequency,
                            )
                            .first
                            .key,
                        style: TextStyle(
                          fontSize: 11,
                          color: context.secondaryColor,
                        ),
                      ),
                    ),
                    if (syncPreference.autoSyncFrequency > 0)
                      _hintTile(
                        context,
                        icon: Icons.warning_amber_outlined,
                        text: l10n.sync_auto_warning,
                      ),
                    if (syncPreference.lastSync != null)
                      ListTile(
                        leading: Icon(
                          Icons.history_toggle_off,
                          color: context.secondaryColor,
                        ),
                        title: Text(
                          "${l10n.last_sync} ${dateFormat(syncPreference.lastSync!.toString(), ref: ref, context: context)} ${dateFormatHour(syncPreference.lastSync!.toString(), context)}",
                          style: TextStyle(
                            fontSize: 11,
                            color: context.secondaryColor,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 15),
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    alignment: WrapAlignment.center,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: !enabled
                            ? null
                            : () {
                                ref
                                    .read(
                                      syncServerProvider(syncId: 1).notifier,
                                    )
                                    .startSync(l10n, false);
                              },
                        icon: const Icon(Icons.sync),
                        label: Text(l10n.sync_button_sync),
                      ),
                      OutlinedButton.icon(
                        onPressed: !enabled
                            ? null
                            : () => _showConfirmDialog(context, ref, true),
                        icon: const Icon(Icons.file_upload_outlined),
                        label: Text(l10n.sync_button_upload),
                      ),
                      OutlinedButton.icon(
                        onPressed: !enabled
                            ? null
                            : () => _showConfirmDialog(context, ref, false),
                        icon: const Icon(Icons.file_download_outlined),
                        label: Text(l10n.sync_button_download),
                      ),
                    ],
                  ),
                ),
                if (progress.active)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 8,
                    ),
                    child: Column(
                      children: [
                        LinearProgressIndicator(value: progress.fraction),
                        const SizedBox(height: 6),
                        Text(
                          progress.fraction != null
                              ? l10n.sync_progress_percent(
                                  (progress.fraction! * 100).round(),
                                )
                              : l10n.sync_progress_indeterminate,
                          style: TextStyle(
                            fontSize: 11,
                            color: context.secondaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),
                SettingsSection(
                  title: l10n.about,
                  children: [
                    _hintTile(
                      context,
                      icon: Icons.info_outline_rounded,
                      text: l10n.syncing_subtitle,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _openSyncServerPage(BuildContext context) async {
    final l10n = l10nLocalizations(context)!;
    if (!await ExternalBrowser.open(syncServerReleaseUrl)) {
      botToast(l10n.update_browser_failed);
    }
  }

  Widget _hintTile(
    BuildContext context, {
    required IconData icon,
    required String text,
  }) {
    return ListTile(
      title: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: context.secondaryColor, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                softWrap: true,
                style: TextStyle(fontSize: 11, color: context.secondaryColor),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _connectionStatusTile(
    BuildContext context,
    WidgetRef ref,
    SyncConnectionStatus status,
  ) {
    final l10n = l10nLocalizations(context)!;
    final (icon, color, label) = switch (status) {
      SyncConnectionStatus.notConfigured => (
        Icons.link_off,
        context.secondaryColor,
        l10n.sync_status_not_configured,
      ),
      SyncConnectionStatus.checking => (
        Icons.sync,
        context.secondaryColor,
        l10n.sync_status_checking,
      ),
      SyncConnectionStatus.connected => (
        Icons.check_circle,
        Colors.green,
        l10n.sync_status_connected,
      ),
      SyncConnectionStatus.unauthorized => (
        Icons.error_outline,
        Colors.red,
        l10n.sync_status_unauthorized,
      ),
      SyncConnectionStatus.unreachable => (
        Icons.error_outline,
        Colors.red,
        l10n.sync_status_unreachable,
      ),
    };
    return ListTile(
      dense: true,
      leading: Icon(icon, color: color, size: 20),
      title: Text(label, style: TextStyle(fontSize: 13, color: color)),
      trailing: IconButton(
        icon: const Icon(Icons.refresh, size: 20),
        onPressed: () {
          ref.read(syncConnectionStateProvider(syncId: 1).notifier).recheck();
        },
      ),
    );
  }

  void _showAutoSyncDialog(
    BuildContext context,
    WidgetRef ref,
    SyncPreference syncPreference,
    Map<String, int> autoSyncOptions,
  ) {
    final l10n = l10nLocalizations(context)!;
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(l10n.sync_auto),
          content: SizedBox(
            width: context.width(0.8),
            child: RadioGroup(
              groupValue: syncPreference.autoSyncFrequency,
              onChanged: (value) async {
                final navigator = Navigator.of(context);
                await ref
                    .read(synchingProvider(syncId: 1).notifier)
                    .setAutoSyncFrequency(value!);
                navigator.pop();
              },
              child: SuperListView.builder(
                shrinkWrap: true,
                itemCount: autoSyncOptions.length,
                itemBuilder: (context, index) {
                  final optionName = autoSyncOptions.keys.elementAt(index);
                  final optionValue = autoSyncOptions.values.elementAt(index);
                  return RadioListTile(
                    dense: true,
                    contentPadding: const EdgeInsets.all(0),
                    value: optionValue,
                    title: Text(optionName),
                  );
                },
              ),
            ),
          ),
          actions: [
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    l10n.cancel,
                    style: TextStyle(color: context.primaryColor),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Future<void> _showConfirmDialog(
    BuildContext context,
    WidgetRef ref,
    bool isUpload,
  ) async {
    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          content: Text(
            isUpload
                ? context.l10n.sync_button_upload_info
                : context.l10n.sync_button_download_info,
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          actions: [
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(context.l10n.cancel),
                ),
                const SizedBox(width: 15),
                ElevatedButton(
                  onPressed: () {
                    ref
                        .read(syncServerProvider(syncId: 1).notifier)
                        .startSync(
                          context.l10n,
                          false,
                          upload: isUpload,
                          download: !isUpload,
                        );
                    Navigator.pop(context);
                  },
                  child: Text(context.l10n.dialog_confirm),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
