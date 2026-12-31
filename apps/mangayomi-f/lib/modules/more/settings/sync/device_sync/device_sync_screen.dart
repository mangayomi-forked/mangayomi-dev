import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi/modules/more/settings/appearance/appearance_screen.dart'
    show SettingsSection;
import 'package:mangayomi/modules/more/settings/sync/device_sync/join_host.dart';
import 'package:mangayomi/modules/more/settings/sync/device_sync/pairing_invite_dialog.dart';
import 'package:mangayomi_core/models/sync_preference.dart';
import 'package:mangayomi_core/modules/more/settings/sync/providers/sync_providers.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi_core/services/sync_host/sync_host_controller.dart';
import 'package:mangayomi_core/utils/date.dart';
import 'package:mangayomi_core/utils/extensions/build_context_extensions.dart';
import 'package:mangayomi_core/utils/platform_utils.dart';
import 'package:mangayomi_sync/mangayomi_sync.dart';
import 'package:material_ui/material_ui.dart';

/// Sync without a server: host it on this device, or join the device that
/// does.
class DeviceSyncScreen extends ConsumerStatefulWidget {
  const DeviceSyncScreen({super.key});

  @override
  ConsumerState<DeviceSyncScreen> createState() => _DeviceSyncScreenState();
}

class _DeviceSyncScreenState extends ConsumerState<DeviceSyncScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => ref.read(syncHostControllerProvider.notifier).loadDevices(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nLocalizations(context)!;
    final prefs = ref.watch(synchingProvider(syncId: 1));
    final host = ref.watch(syncHostControllerProvider);
    final joined = prefs.hostFingerprint != null;

    final String? hostStatus;
    if (host.running) {
      hostStatus = l10n.device_sync_host_running('${host.port}');
    } else if (host.error != null) {
      hostStatus = l10n.device_sync_host_failed('${host.error}');
    } else {
      hostStatus = null;
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.device_sync)),
      body: SingleChildScrollView(
        padding: pageInsets(context),
        child: Column(
          children: [
            SettingsSection(
              title: l10n.device_sync_host_section,
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.dns_outlined),
                  title: Text(l10n.device_sync_host),
                  subtitle: hostStatus == null ? null : Text(hostStatus),
                  value: prefs.hostEnabled,
                  onChanged: host.busy
                      ? null
                      : (on) => _setHosting(on, prefs),
                ),
                _hint(context, l10n.device_sync_host_info),
                if (host.running)
                  ListTile(
                    leading: const Icon(Icons.qr_code_2),
                    title: Text(l10n.device_sync_add_device),
                    onTap: () => showPairingInvite(context, ref),
                  ),
              ],
            ),
            if (prefs.hostEnabled || host.devices.isNotEmpty)
              SettingsSection(
                title: l10n.device_sync_paired_devices,
                children: [
                  if (host.devices.isEmpty)
                    ListTile(
                      enabled: false,
                      leading: const Icon(Icons.devices_outlined),
                      title: Text(l10n.device_sync_no_paired),
                    ),
                  for (final device in host.devices) _deviceRow(device),
                ],
              ),
            if (!prefs.hostEnabled)
              SettingsSection(
                title: l10n.device_sync_join_section,
                children: [
                  _hint(context, l10n.device_sync_join_info),
                  if (joined) ...[
                    ListTile(
                      leading: const Icon(Icons.check_circle_outline),
                      title: Text(syncTargetLabel(context, prefs)),
                    ),
                    ListTile(
                      leading: const Icon(Icons.link_off),
                      title: Text(l10n.device_sync_leave),
                      onTap: _leave,
                    ),
                  ],
                  if (canScanInvites)
                    ListTile(
                      leading: const Icon(Icons.qr_code_scanner),
                      title: Text(l10n.device_sync_scan),
                      onTap: () => scanInvite(context, ref),
                    ),
                  ListTile(
                    leading: const Icon(Icons.content_paste),
                    title: Text(l10n.device_sync_paste),
                    onTap: () => pasteInvite(context, ref),
                  ),
                ],
              ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _hint(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline_rounded,
            color: context.secondaryColor,
            size: 20,
          ),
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
    );
  }

  Widget _deviceRow(PairedDevice device) {
    final l10n = l10nLocalizations(context)!;
    final date = dateFormat(
      '${device.pairedAt}',
      ref: ref,
      context: context,
      useRelativeTimesTamps: false,
    );
    return ListTile(
      leading: const Icon(Icons.smartphone),
      title: Text(device.name),
      subtitle: Text(l10n.device_sync_paired_on(date)),
      trailing: IconButton(
        tooltip: l10n.remove,
        icon: const Icon(Icons.delete_outline),
        onPressed: () async {
          final confirmed = await showSyncConfirm(
            context,
            title: l10n.device_sync_forget_title(device.name),
            message: l10n.device_sync_forget_message,
            confirmLabel: l10n.remove,
            destructive: true,
          );
          if (!confirmed) return;
          await ref
              .read(syncHostControllerProvider.notifier)
              .forget(device.fingerprint);
        },
      ),
    );
  }

  Future<void> _setHosting(bool on, SyncPreference prefs) async {
    final l10n = l10nLocalizations(context)!;
    final controller = ref.read(syncHostControllerProvider.notifier);
    final synching = ref.read(synchingProvider(syncId: 1).notifier);
    if (on) {
      if (prefs.server != SyncPreference.thisDeviceHost &&
          !await confirmSyncTargetChange(context, prefs)) {
        return;
      }
      await controller.start();
      if (!ref.read(syncHostControllerProvider).running) return;
      await synching.setHostEnabled(true);
      if (prefs.server != SyncPreference.thisDeviceHost) {
        await synching.useThisDeviceAsHost();
      }
      await synching.setSyncOn(true);
      return;
    }
    final confirmed = await showSyncConfirm(
      context,
      title: l10n.device_sync_stop_host_title,
      message: l10n.device_sync_stop_host_message,
      confirmLabel: l10n.dialog_confirm,
      destructive: true,
    );
    if (!confirmed) return;
    await controller.stop();
    await synching.setHostEnabled(false);
    if (ref.read(synchingProvider(syncId: 1)).server ==
        SyncPreference.thisDeviceHost) {
      await synching.leaveHost();
    }
  }

  Future<void> _leave() async {
    final l10n = l10nLocalizations(context)!;
    final confirmed = await showSyncConfirm(
      context,
      title: l10n.device_sync_leave,
      confirmLabel: l10n.dialog_confirm,
      destructive: true,
    );
    if (!confirmed) return;
    await ref.read(synchingProvider(syncId: 1).notifier).leaveHost();
  }
}
