import 'dart:convert';

import 'package:mangayomi_core/models/sync_preference.dart';
import 'package:mangayomi_core/modules/more/settings/sync/providers/sync_providers.dart';
import 'package:mangayomi_core/services/http/m_client.dart';
import 'package:mangayomi_core/services/secure_storage.dart';
import 'package:mangayomi_core/src/rust/api/sync_host.dart';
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
    final host = _hostStatus(prefs);
    if (host != null) return host;
    final server = prefs.server ?? '';
    final authToken = prefs.authToken ?? '';
    if (server.isEmpty || authToken.isEmpty) {
      return SyncConnectionStatus.notConfigured;
    }
    _check(server, authToken);
    return SyncConnectionStatus.checking;
  }

  void recheck() {
    final prefs = ref.read(synchingProvider(syncId: syncId));
    final host = _hostStatus(prefs);
    if (host != null) {
      state = host;
      return;
    }
    final server = prefs.server ?? '';
    final authToken = prefs.authToken ?? '';
    if (server.isEmpty || authToken.isEmpty) {
      state = SyncConnectionStatus.notConfigured;
      return;
    }
    state = SyncConnectionStatus.checking;
    _check(server, authToken);
  }

  /// For a host: this device's own is always there; another device's is
  /// checked in the background. Null when [prefs] is not about a host.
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
      final identity = await _peerIdentity();
      final body = utf8.encode(jsonEncode({'since': _maxSafeInteger}));
      SyncPeerResponse? response;
      Object? failure;
      StackTrace? failureStack;
      for (final address in addresses) {
        try {
          response = await SyncPeerClient(
            identity: identity,
            baseUrl: address,
            hostFingerprint: fingerprint,
            timeoutSeconds: 6,
          ).sendSync(body: body);
          break;
        } catch (error, stack) {
          failure = error;
          failureStack = stack;
        }
      }
      if (response == null) Error.throwWithStackTrace(failure!, failureStack!);
      result = response.status == 200
          ? SyncConnectionStatus.connected
          : SyncConnectionStatus.unauthorized;
    } catch (_) {
      result = SyncConnectionStatus.unreachable;
    }
    if (ref.mounted) state = result;
  }

  /// This device's identity, made the first time it is needed. Same
  /// secure-storage entry as the host service reads.
  Future<SyncIdentity> _peerIdentity() async {
    final stored = await secureStorage.read(key: _identityKey);
    if (stored != null) {
      final json = jsonDecode(stored) as Map<String, dynamic>;
      final certificatePem = json['certificatePem'] as String;
      return SyncIdentity(
        privateKeyPem: json['privateKeyPem'] as String,
        certificatePem: certificatePem,
        fingerprint: syncFingerprintOfCertificate(
          certificatePem: certificatePem,
        ),
      );
    }
    final identity = await syncGenerateIdentity();
    await secureStorage.write(
      key: _identityKey,
      value: jsonEncode({
        'privateKeyPem': identity.privateKeyPem,
        'certificatePem': identity.certificatePem,
      }),
    );
    return identity;
  }

  static const _identityKey = 'sync_identity';

  static const _maxSafeInteger = 9007199254740991;

  Future<void> _check(String server, String authToken) async {
    final http = MClient.init(reqcopyWith: {'useDartHttpClient': true});
    final url = server.endsWith('/')
        ? server.substring(0, server.length - 1)
        : server;
    SyncConnectionStatus result;
    try {
      final response = await http
          .get(
            Uri.parse('$url/api/account/settings'),
            headers: {
              'Cookie': 'id=$authToken',
              'Authorization': 'Bearer $authToken',
            },
          )
          .timeout(const Duration(seconds: 6));
      if (response.statusCode == 200 || response.statusCode == 404) {
        result = SyncConnectionStatus.connected;
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        result = SyncConnectionStatus.unauthorized;
      } else {
        result = SyncConnectionStatus.unreachable;
      }
    } catch (_) {
      result = SyncConnectionStatus.unreachable;
    }
    if (ref.mounted) {
      state = result;
    }
  }
}
