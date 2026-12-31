// The wire version line a build speaks, so a mismatch fails with a message
// naming the side to update instead of a generic refusal. Compatible builds
// share the same MAJOR.MINOR: a patch difference may only add to the wire,
// never change what is already there. Builds from before this check send no
// version and speak [syncApiBaselineVersion], so they count as that.
const syncApiVersion = '0.1.0';
const syncApiBaselineVersion = '0.1.0';
const syncApiVersionKey = 'apiVersion';

/// Who is on the other end of a sync: a device, the standalone sync server,
/// or a host that did not say.
enum SyncTargetKind { device, server, unknown }

enum SyncApiVerdict { compatible, targetNeedsUpdate, appNeedsUpdate }

class SyncApiCheck {
  const SyncApiCheck(this.verdict, {this.requiredVersion, this.peerVersion});

  final SyncApiVerdict verdict;

  /// The line the other end must reach, such as `0.1.x`, when it is behind.
  final String? requiredVersion;

  /// The other end's version, as parsed: normalized, or the baseline when it
  /// sent none or an unreadable one.
  final String? peerVersion;
}

class SyncApiHostReply {
  const SyncApiHostReply(this.status, this.body);

  final int status;
  final Map<String, dynamic> body;
}

final _versionPattern = RegExp(r'^(\d+)\.(\d+)(?:\.(\d+))?$');

({int major, int minor, int patch, String normalized}) _parseVersion(
  String? raw,
) {
  var source = raw;
  var match = source == null ? null : _versionPattern.firstMatch(source);
  if (match == null) {
    source = syncApiBaselineVersion;
    match = _versionPattern.firstMatch(source)!;
  }
  final major = int.parse(match[1]!);
  final minor = int.parse(match[2]!);
  final patch = int.parse(match[3] ?? '0');
  final normalized = match[3] == null
      ? '$major.$minor.0'
      : '$major.$minor.$patch';
  return (major: major, minor: minor, patch: patch, normalized: normalized);
}

SyncApiCheck checkSyncApiVersion(String? peerVersion) {
  final own = _parseVersion(syncApiVersion);
  final peer = _parseVersion(peerVersion);
  final required = '${own.major}.${own.minor}.x';
  if (peer.major == own.major && peer.minor == own.minor) {
    return SyncApiCheck(
      SyncApiVerdict.compatible,
      peerVersion: peer.normalized,
    );
  }
  if (peer.major < own.major ||
      (peer.major == own.major && peer.minor < own.minor)) {
    return SyncApiCheck(
      SyncApiVerdict.targetNeedsUpdate,
      requiredVersion: required,
      peerVersion: peer.normalized,
    );
  }
  return SyncApiCheck(
    SyncApiVerdict.appNeedsUpdate,
    peerVersion: peer.normalized,
  );
}

/// Whether [json] is a version probe: a request whose only job is to learn
/// the host's version, never to move data (`since: -1` is not a valid sync).
bool isSyncApiProbe(Object? json) =>
    json is Map && json['apiVersion'] is String && json['since'] == -1;

Map<String, dynamic> syncApiProbeRequest() => {
  'apiVersion': syncApiVersion,
  'since': -1,
};

Map<String, dynamic> syncApiHostInfo(SyncTargetKind kind) => {
  'apiVersion': syncApiVersion,
  'kind': kind.name,
};

SyncTargetKind parseSyncTargetKind(Object? name) => switch (name) {
  'server' => SyncTargetKind.server,
  'device' => SyncTargetKind.device,
  _ => SyncTargetKind.unknown,
};

/// The reply a host gives [json] instead of syncing, or null when the
/// request is compatible and should be handled normally.
SyncApiHostReply? syncApiHostReply(
  Object? json, {
  required SyncTargetKind kind,
}) {
  if (json is! Map) return null;
  if (isSyncApiProbe(json)) {
    // A probe never syncs data, whatever its version: answering tells the
    // device whether to go ahead with the real request at all.
    return SyncApiHostReply(200, syncApiHostInfo(kind));
  }
  final peer = json[syncApiVersionKey] is String
      ? json[syncApiVersionKey] as String
      : null;
  if (checkSyncApiVersion(peer).verdict != SyncApiVerdict.compatible) {
    return SyncApiHostReply(426, {
      'error': 'api_version',
      ...syncApiHostInfo(kind),
    });
  }
  return null;
}
