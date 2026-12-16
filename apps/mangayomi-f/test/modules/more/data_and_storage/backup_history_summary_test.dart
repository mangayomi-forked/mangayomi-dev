import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mangayomi/modules/more/data_and_storage/providers/proto/BackupHistory.pb.dart';
import 'package:mangayomi/modules/more/data_and_storage/providers/restore.dart';

void main() {
  test('sums readDuration in seconds and keeps the latest lastRead', () {
    final summary = summarizeBackupHistory([
      BackupHistory(lastRead: Int64(1_000), readDuration: Int64(1500)),
      BackupHistory(lastRead: Int64(3_000), readDuration: Int64(2500)),
      // A never-read entry has no lastRead but still carries time.
      BackupHistory(readDuration: Int64(1000)),
    ]);
    expect(summary.seconds, 5);
    expect(summary.lastReadMs, 3_000);
  });

  test('an empty history has no time and no last read', () {
    final summary = summarizeBackupHistory([]);
    expect(summary.seconds, 0);
    expect(summary.lastReadMs, isNull);
  });
}
