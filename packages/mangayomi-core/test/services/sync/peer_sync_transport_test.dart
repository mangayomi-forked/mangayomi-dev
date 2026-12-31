import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mangayomi_core/models/sync_preference.dart';
import 'package:mangayomi_core/services/sync/sync_transport.dart';
import 'package:mangayomi_core/src/rust/api/sync_host.dart';
import 'package:mangayomi_sync/mangayomi_sync.dart';

/// A host at one address: answering, refusing, or not there at all.
class _FakeClient implements SyncPeerClient {
  _FakeClient(this.address, this.reachable, {this.status = 200, this.answer});

  final String address;
  bool reachable;
  final int status;
  final Map<String, dynamic>? answer;
  var calls = 0;
  final bodies = <Map<String, dynamic>>[];

  @override
  Future<SyncPeerResponse> sendSync({required List<int> body}) async {
    calls++;
    bodies.add(jsonDecode(utf8.decode(body)) as Map<String, dynamic>);
    if (!reachable) throw const SocketException('unreachable');
    return SyncPeerResponse(
      status: status,
      body: Uint8List.fromList(
        utf8.encode(jsonEncode(answer ?? {'at': address})),
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late Map<String, _FakeClient> clients;
  late List<String> reached;

  PeerSyncTransport transport(List<String> addresses) =>
      PeerSyncTransport.trying(
        addresses,
        (address) => clients[address]!,
        onReached: reached.add,
      );

  setUp(() {
    reached = [];
    clients = {
      'home': _FakeClient('home', false),
      'domain': _FakeClient('domain', true),
    };
  });

  test('an address that does not answer gives way to the next', () async {
    final peer = transport(['home', 'domain']);
    expect(await peer.postSync({}), {'at': 'domain'});
    expect(reached, ['domain']);

    // Stays with the one that answered, without trying the other again.
    expect(await peer.postSync({}), {'at': 'domain'});
    expect(clients['home']!.calls, 1);
    expect(reached, ['domain']);
  });

  test('the address that answers first is not reported', () async {
    clients['home']!.reachable = true;
    expect(await transport(['home', 'domain']).postSync({}), {'at': 'home'});
    expect(reached, isEmpty);
    expect(clients['domain']!.calls, 0);
  });

  test('a refusal is the answer: no other address is tried', () async {
    clients['home'] = _FakeClient('home', true, status: 403);
    await expectLater(
      transport(['home', 'domain']).postSync({}),
      throwsA(isA<SyncRefused>().having((e) => e.status, 'status', 403)),
    );
    expect(clients['domain']!.calls, 0);
  });

  test('a refused request says which row, told by its name', () async {
    clients['home'] = _FakeClient(
      'home',
      true,
      status: 400,
      answer: {'error': 'manga[1].link'},
    );
    final body = {
      'manga': [
        {'name': 'First'},
        {'name': 'Second'},
      ],
    };
    final refused = await transport(['home'])
        .postSync(body)
        .then<SyncRefused?>(
          (_) => null,
          onError: (Object e) => e as SyncRefused,
        );
    expect(refused!.invalidRequest, isTrue);
    expect(refused.reason, 'manga[1].link');
    expect(refused.describe(body), '"Second" (link)');
    // A reason that names no row of the request is told as it is.
    expect(SyncRefused(400, 'since').describe(body), 'since');
    expect(SyncRefused(401).describe(body), 'HTTP 401');
  });

  test('when none answers, the failure is thrown', () async {
    clients['domain']!.reachable = false;
    await expectLater(
      transport(['home', 'domain']).postSync({}),
      throwsA(isA<SocketException>()),
    );
  });

  group('checkVersion', () {
    test('sends a probe with the version and since -1', () async {
      clients['home'] = _FakeClient(
        'home',
        true,
        answer: {'apiVersion': syncApiVersion, 'kind': 'device'},
      );
      await transport(['home']).checkVersion();
      expect(clients['home']!.bodies.single, {
        'apiVersion': syncApiVersion,
        'since': -1,
      });
    });

    test('a same-line answer passes', () async {
      clients['home'] = _FakeClient(
        'home',
        true,
        answer: {'apiVersion': '0.1.9', 'kind': 'server'},
      );
      await transport(['home']).checkVersion();
    });

    test('a higher line throws appNeedsUpdate with the kind', () async {
      clients['home'] = _FakeClient(
        'home',
        true,
        answer: {'apiVersion': '0.2.0', 'kind': 'server'},
      );
      await expectLater(
        transport(['home']).checkVersion(),
        throwsA(
          isA<SyncApiIncompatible>()
              .having(
                (e) => e.check.verdict,
                'verdict',
                SyncApiVerdict.appNeedsUpdate,
              )
              .having((e) => e.kind, 'kind', SyncTargetKind.server),
        ),
      );
    });

    test('a lower line throws targetNeedsUpdate with the line', () async {
      clients['home'] = _FakeClient(
        'home',
        true,
        answer: {'apiVersion': '0.0.9', 'kind': 'device'},
      );
      await expectLater(
        transport(['home']).checkVersion(),
        throwsA(
          isA<SyncApiIncompatible>()
              .having(
                (e) => e.check.verdict,
                'verdict',
                SyncApiVerdict.targetNeedsUpdate,
              )
              .having(
                (e) => e.check.requiredVersion,
                'requiredVersion',
                '0.1.x',
              )
              .having((e) => e.kind, 'kind', SyncTargetKind.device),
        ),
      );
    });

    test('a host that refuses the probe for since is the baseline', () async {
      clients['home'] = _FakeClient(
        'home',
        true,
        status: 400,
        answer: {'error': 'since'},
      );
      await transport(['home']).checkVersion();
    });

    test('a 426 answer throws with its version and kind', () async {
      clients['home'] = _FakeClient(
        'home',
        true,
        status: 426,
        answer: {
          'error': 'api_version',
          'apiVersion': '0.2.0',
          'kind': 'server',
        },
      );
      await expectLater(
        transport(['home']).checkVersion(),
        throwsA(
          isA<SyncApiIncompatible>()
              .having(
                (e) => e.check.verdict,
                'verdict',
                SyncApiVerdict.appNeedsUpdate,
              )
              .having((e) => e.kind, 'kind', SyncTargetKind.server),
        ),
      );
    });

    test('an unreachable first address gives way for the probe', () async {
      clients['domain'] = _FakeClient(
        'domain',
        true,
        answer: {'apiVersion': '0.1.0', 'kind': 'server'},
      );
      await transport(['home', 'domain']).checkVersion();
      expect(clients['home']!.calls, 1);
      expect(clients['domain']!.calls, 1);
      expect(reached, ['domain']);
    });

    test('a refusal is the answer: no other address is tried', () async {
      clients['home'] = _FakeClient('home', true, status: 403);
      await expectLater(
        transport(['home', 'domain']).checkVersion(),
        throwsA(isA<SyncRefused>().having((e) => e.status, 'status', 403)),
      );
      expect(clients['domain']!.calls, 0);
    });
  });

  test('a 426 on a sync request throws the incompatibility', () async {
    clients['home'] = _FakeClient(
      'home',
      true,
      status: 426,
      answer: {'error': 'api_version', 'apiVersion': '0.0.1', 'kind': 'server'},
    );
    await expectLater(
      transport(['home', 'domain']).postSync({}),
      throwsA(
        isA<SyncApiIncompatible>()
            .having(
              (e) => e.check.verdict,
              'verdict',
              SyncApiVerdict.targetNeedsUpdate,
            )
            .having((e) => e.kind, 'kind', SyncTargetKind.server),
      ),
    );
    expect(clients['domain']!.calls, 0);
  });

  test('the addresses to try put the last one that answered first', () {
    final prefs = SyncPreference(
      server: 'https://10.0.0.2:53319',
      hostFingerprint: 'F',
      hostAddresses: [
        'https://sync.example.com:53319',
        'https://10.0.0.2:53319',
      ],
    );
    expect(prefs.peerAddresses, [
      'https://10.0.0.2:53319',
      'https://sync.example.com:53319',
    ]);
    expect(SyncPreference(server: 'https://a:1').peerAddresses, [
      'https://a:1',
    ]);
    expect(
      SyncPreference.fromJson(prefs.toJson()).hostAddresses,
      prefs.hostAddresses,
    );
  });
}
