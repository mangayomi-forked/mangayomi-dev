import 'package:mangayomi_core/models/sync_preference.dart';
import 'package:mangayomi_core/modules/more/settings/sync/providers/sync_providers.dart';
import 'package:mangayomi_core/services/sync/sync_transport.dart';
import 'package:mangayomi_core/services/sync_host/sync_secrets.dart';
import 'package:mangayomi_core/src/rust/api/sync_host.dart';
import 'package:mangayomi_sync/mangayomi_sync.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'sync_connection_status_provider.g.dart';

enum SyncConnectionStatus {
  notConfigured,
  checking,
  connected,
  unauthorized,
  unreachable,
}

@riverpod
class SyncConnectionState extends _$SyncConnectionState {
  @override
  SyncConnectionStatus build({required int syncId}) {
    final prefs = ref.watch(synchingProvider(syncId: syncId));
    return _hostStatus(prefs) ?? SyncConnectionStatus.notConfigured;
  }

  void recheck() {
    final prefs = ref.read(synchingProvider(syncId: syncId));
    state = _hostStatus(prefs) ?? SyncConnectionStatus.notConfigured;
  }

  /// For a host: this device's own is always there; another device's is
  /// checked in the background. Null when [prefs] has no host configured.
  SyncConnectionStatus? _hostStatus(SyncPreference prefs) {
    if (prefs.server == SyncPreference.thisDeviceHost) {
      return SyncConnectionStatus.connected;
    }
    final fingerprint = prefs.hostFingerprint;
    if (fingerprint == null) return null;
    _checkHost(prefs.peerAddresses, fingerprint);
    return SyncConnectionStatus.checking;
  }

  /// A sync that asks for nothing: answered when the host is there and
  /// still knows this device. The host's refusal is unauthorized;
  /// anything else is unreachable, shown as such and not as an error.
  Future<void> _checkHost(List<String> addresses, String fingerprint) async {
    SyncConnectionStatus result;
    try {
      if (addresses.isEmpty) throw StateError('No host address');
      final identity = await SyncSecrets().identity();
      await PeerSyncTransport.trying(
        addresses,
        (address) => SyncPeerClient(
          identity: identity,
          baseUrl: address,
          hostFingerprint: fingerprint,
          timeoutSeconds: 6,
        ),
      ).postSync({'apiVersion': syncApiVersion, 'since': _maxSafeInteger});
      result = SyncConnectionStatus.connected;
    } on SyncRefused catch (refused) {
      result = refused.status == 401 || refused.status == 403
          ? SyncConnectionStatus.unauthorized
          : SyncConnectionStatus.unreachable;
    } catch (_) {
      // Unreachable is the answer here, shown as such: not an error.
      result = SyncConnectionStatus.unreachable;
    }
    if (ref.mounted) state = result;
  }

  static const _maxSafeInteger = 9007199254740991;
}
