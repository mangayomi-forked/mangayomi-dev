import 'package:flutter_test/flutter_test.dart';
import 'package:mangayomi_core/services/sync_host/peer_pairing.dart';
import 'package:mangayomi_sync/mangayomi_sync.dart';

PairingInvite inviteWith(String apiVersion) => PairingInvite(
  addresses: ['https://127.0.0.1:1'],
  fingerprint: 'AB' * 32,
  code: 'ABCD-EFGH-JKMN',
  apiVersion: apiVersion,
);

void main() {
  test(
    'an invite from an older line is refused before any host call',
    () async {
      final result = await pairWithHost(inviteWith('0.0.9'));
      expect(result.outcome, PeerPairingOutcome.targetNeedsUpdate);
      expect(result.server, isNull);
      expect(result.apiCheck!.requiredVersion, '0.1.x');
      expect(result.apiCheck!.verdict, SyncApiVerdict.targetNeedsUpdate);
    },
  );

  test('an invite from a newer line is refused before any host call', () async {
    final result = await pairWithHost(inviteWith('0.2.0'));
    expect(result.outcome, PeerPairingOutcome.appNeedsUpdate);
    expect(result.server, isNull);
    expect(result.apiCheck!.verdict, SyncApiVerdict.appNeedsUpdate);
  });
}
