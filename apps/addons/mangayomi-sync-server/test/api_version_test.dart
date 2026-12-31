import 'package:mangayomi_sync/mangayomi_sync.dart';
import 'package:mangayomi_sync_server/src/admin.dart';
import 'package:test/test.dart';

void main() {
  test('the server version and the wire line share major and minor', () {
    final server = serverVersion.split('.');
    final api = syncApiVersion.split('.');
    expect(server[0], api[0]);
    expect(server[1], api[1]);
  });
}
