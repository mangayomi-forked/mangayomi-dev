import 'package:isar_community/isar.dart';
part 'sync_preference.g.dart';

@collection
@Name("Sync Preference")
class SyncPreference {
  Id? syncId;

  /// Legacy account-sync field, no longer written or read. Kept in the
  /// stored schema so existing rows keep their property ids.
  String? email;

  /// Legacy account-sync field, no longer written or read. Kept in the
  /// stored schema so existing rows keep their property ids.
  String? authToken;

  int? since;

  String? sessionToken;

  /// `https://ip:port` of a host on another device, or [thisDeviceHost].
  String? server;

  bool syncOn = false;

  int autoSyncFrequency = 0;

  int? lastSync;

  /// Every address the host's invite gave, [server] among them: tried in
  /// turn when [server] does not answer, such as a home network address
  /// away from home.
  List<String>? hostAddresses;

  /// Whether this device hosts sync for the others, from app launch on.
  bool hostEnabled = false;

  /// The SHA-256 of the host's certificate when [server] is a host on
  /// another device: the only certificate this device accepts from it.
  String? hostFingerprint;

  SyncPreference({
    this.syncId,
    this.email,
    this.authToken,
    this.since,
    this.sessionToken,
    this.server,
    this.syncOn = false,
    this.autoSyncFrequency = 0,
    this.lastSync,
    this.hostAddresses,
    this.hostEnabled = false,
    this.hostFingerprint,
  });

  SyncPreference.fromJson(Map<String, dynamic> json) {
    syncId = json['syncId'];
    email = json['email'];
    authToken = json['authToken'];
    since = json['since'];
    sessionToken = json['sessionToken'];
    server = json['server'];
    syncOn = json['syncOn'] ?? false;
    autoSyncFrequency = json['autoSyncFrequency'] ?? 0;
    lastSync = json['lastSync'];
    hostAddresses = (json['hostAddresses'] as List?)?.cast<String>();
    hostEnabled = json['hostEnabled'] ?? false;
    hostFingerprint = json['hostFingerprint'];
  }

  Map<String, dynamic> toJson() => {
    'syncId': syncId,
    'email': email,
    'authToken': authToken,
    'since': since,
    'sessionToken': sessionToken,
    'server': server,
    'syncOn': syncOn,
    'autoSyncFrequency': autoSyncFrequency,
    'lastSync': lastSync,
    'hostAddresses': hostAddresses,
    'hostEnabled': hostEnabled,
    'hostFingerprint': hostFingerprint,
  };

  /// [server] when this device syncs with the host it runs itself.
  static const thisDeviceHost = 'mangayomi-sync://this-device';

  /// The addresses to try for the host, the one that last answered first.
  @ignore
  List<String> get peerAddresses => [
    ?server,
    for (final address in hostAddresses ?? const <String>[])
      if (address != server) address,
  ];

  /// Whether this device has a host to sync with: a paired host or the host
  /// this device runs itself.
  @ignore
  bool get isConnected =>
      (server?.isNotEmpty ?? false) &&
      (hostFingerprint != null || server == thisDeviceHost);
}
