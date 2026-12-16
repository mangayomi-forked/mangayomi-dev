// How a sync request reaches what this device syncs with: the sync server
// over HTTP, which speaks the `/api/sync/v1` protocol.
import 'dart:convert';

import 'package:mangayomi_core/services/sync/sync_api_client.dart';

abstract interface class SyncTransport {
  /// Whether the other end speaks this build's protocol.
  Future<bool> checkVersion();

  /// The decoded response. Throws [SyncRefused] when the other end refused
  /// the request, and what reaching it threw when it could not be reached.
  Future<Map<String, dynamic>> postSync(Map<String, dynamic> body);
}

/// The other end answered a sync request with a refusal.
class SyncRefused implements Exception {
  SyncRefused(this.status, [this.reason]);

  /// [status], with the reason the other end gave in [body], if any.
  factory SyncRefused.fromBody(int status, List<int> body) {
    String? reason;
    try {
      final json = jsonDecode(utf8.decode(body));
      if (json is Map && json['error'] is String) reason = json['error'];
    } on FormatException {
      // No JSON: a refusal without a reason, such as an unpaired device's.
    }
    return SyncRefused(status, reason);
  }

  final int status;

  /// What the other end found wrong, such as `manga[39].link`: the row of
  /// the request, by its place, and its field.
  final String? reason;

  /// Whether the other end refused the request itself, not this device.
  bool get invalidRequest => status == 400;

  /// [reason] told with the row it names: `"Title" (link)` for
  /// `manga[39].link`, when [body] holds that manga.
  String describe(Map<String, dynamic> body) {
    final reason = this.reason;
    if (reason == null) return 'HTTP $status';
    final match = RegExp(r'^(\w+)\[(\d+)\]\.(\w+)$').firstMatch(reason);
    if (match == null) return reason;
    final rows = body[match[1]];
    final index = int.parse(match[2]!);
    if (rows is! List || index >= rows.length) return reason;
    final row = rows[index];
    final name = row is Map
        ? (row['name'] ?? row['title'] ?? row['chapterName'])
        : null;
    return name is String && name.isNotEmpty ? '"$name" (${match[3]})' : reason;
  }

  @override
  String toString() =>
      'SyncRefused: HTTP $status${reason == null ? '' : ', $reason'}';
}

class HttpSyncTransport implements SyncTransport {
  HttpSyncTransport(this._client, this.server, this.accessToken);

  final SyncApiClient _client;
  final String server;
  final String accessToken;

  @override
  Future<bool> checkVersion() => _client.checkVersion(server);

  @override
  Future<Map<String, dynamic>> postSync(Map<String, dynamic> body) =>
      _client.postSync(server, accessToken, body);
}
