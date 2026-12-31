import 'package:mangayomi_sync/mangayomi_sync.dart';
import 'package:test/test.dart';

void main() {
  test('same line, another patch, is compatible', () {
    for (final version in ['0.1.0', '0.1.9', '0.1.99', '0.1']) {
      final check = checkSyncApiVersion(version);
      expect(check.verdict, SyncApiVerdict.compatible, reason: version);
      expect(check.requiredVersion, isNull);
    }
  });

  test('a missing version is the baseline, and compatible', () {
    final check = checkSyncApiVersion(null);
    expect(check.verdict, SyncApiVerdict.compatible);
    expect(check.peerVersion, '0.1.0');
  });

  test('an unreadable version is the baseline, and compatible', () {
    for (final raw in ['', 'x', '1', '0.1.0.0', 'v0.1.0', '0.1.x']) {
      final check = checkSyncApiVersion(raw);
      expect(check.verdict, SyncApiVerdict.compatible, reason: raw);
      expect(check.peerVersion, '0.1.0', reason: raw);
    }
  });

  test('a lower patch is not behind', () {
    expect(checkSyncApiVersion('0.1.0').verdict, SyncApiVerdict.compatible);
  });

  test('a lower minor needs the target updated', () {
    final check = checkSyncApiVersion('0.0.9');
    expect(check.verdict, SyncApiVerdict.targetNeedsUpdate);
    expect(check.requiredVersion, '0.1.x');
  });

  test('a higher minor needs this app updated', () {
    final check = checkSyncApiVersion('0.2.0');
    expect(check.verdict, SyncApiVerdict.appNeedsUpdate);
  });

  test('a lower major needs the target updated', () {
    // The own major is 0, so no version has a lower one; the comparison is
    // still exercised by the lower minor and via the shared rule. A
    // higher major is refused below.
    expect(
      checkSyncApiVersion('0.0.9').verdict,
      SyncApiVerdict.targetNeedsUpdate,
    );
  });

  test('a higher major needs this app updated', () {
    expect(checkSyncApiVersion('1.1.0').verdict, SyncApiVerdict.appNeedsUpdate);
  });

  test('the required version is the own line with x', () {
    final own = syncApiVersion.split('.');
    expect(
      checkSyncApiVersion('0.0.1').requiredVersion,
      '${own[0]}.${own[1]}.x',
    );
  });

  test('a probe is recognised by version and since -1', () {
    expect(isSyncApiProbe(syncApiProbeRequest()), isTrue);
    expect(isSyncApiProbe({'since': -1}), isFalse);
    expect(isSyncApiProbe({'apiVersion': '0.1.0', 'since': 0}), isFalse);
    expect(isSyncApiProbe('nope'), isFalse);
    expect(isSyncApiProbe(null), isFalse);
  });

  test('a host answers a probe with its info, never a refusal', () {
    final reply = syncApiHostReply(
      syncApiProbeRequest(),
      kind: SyncTargetKind.server,
    )!;
    expect(reply.status, 200);
    expect(reply.body['apiVersion'], syncApiVersion);
    expect(reply.body['kind'], 'server');
    // Even a probe claiming another line only learns who answers.
    final odd = syncApiHostReply({
      'apiVersion': '9.9.9',
      'since': -1,
    }, kind: SyncTargetKind.device)!;
    expect(odd.status, 200);
    expect(odd.body['kind'], 'device');
  });

  test('a compatible request is left alone', () {
    expect(syncApiHostReply({'since': 0}, kind: SyncTargetKind.server), isNull);
    expect(
      syncApiHostReply({
        'apiVersion': syncApiVersion,
        'since': 0,
      }, kind: SyncTargetKind.server),
      isNull,
    );
  });

  test('an old request is refused with 426 and the host info', () {
    final reply = syncApiHostReply({
      'apiVersion': '0.0.1',
      'since': 0,
    }, kind: SyncTargetKind.server)!;
    expect(reply.status, 426);
    expect(reply.body['error'], 'api_version');
    expect(reply.body['apiVersion'], syncApiVersion);
    expect(reply.body['kind'], 'server');
  });

  test('a new request is refused with 426 and the host info', () {
    final reply = syncApiHostReply({
      'apiVersion': '9.9.9',
      'since': 0,
    }, kind: SyncTargetKind.device)!;
    expect(reply.status, 426);
    expect(reply.body['error'], 'api_version');
    expect(reply.body['apiVersion'], syncApiVersion);
    expect(reply.body['kind'], 'device');
  });

  test('a non-map request is left for normal validation', () {
    expect(syncApiHostReply([], kind: SyncTargetKind.server), isNull);
    expect(syncApiHostReply(null, kind: SyncTargetKind.server), isNull);
  });

  test('target kinds round-trip and unknown falls back', () {
    expect(parseSyncTargetKind('server'), SyncTargetKind.server);
    expect(parseSyncTargetKind('device'), SyncTargetKind.device);
    expect(parseSyncTargetKind('tablet'), SyncTargetKind.unknown);
    expect(parseSyncTargetKind(null), SyncTargetKind.unknown);
  });
}
