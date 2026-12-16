import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mangayomi_core/utils/error_toast.dart';
import 'package:mangayomi_core/utils/log/logger.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory directory;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('app_logger_test');
  });

  tearDown(() async {
    await AppLogger.dispose();
    await directory.delete(recursive: true);
  });

  File logFile() => File(p.join(directory.path, 'logs.txt'));

  test('writes when the switch is on and appends across a restart', () async {
    await AppLogger.init(enabled: true, directory: directory);
    AppLogger.log('first session line');
    expect(AppLogger.filePath, logFile().path);
    await AppLogger.dispose();

    expect(logFile().existsSync(), isTrue);

    // A restart: the next session appends to the same file, it does not
    // replace it.
    await AppLogger.init(enabled: true, directory: directory);
    AppLogger.log('second session line');
    await AppLogger.dispose();

    final contents = await logFile().readAsString();
    expect(contents, contains('first session line'));
    expect(contents, contains('second session line'));
  });

  test('stays silent when the switch is off', () async {
    await AppLogger.init(enabled: false, directory: directory);
    AppLogger.log('must not be written');
    await AppLogger.dispose();

    expect(logFile().existsSync(), isFalse);
  });

  test('writes what was logged before the writer started', () async {
    await AppLogger.init(enabled: false, directory: directory);
    AppLogger.log('before the switch');
    await AppLogger.dispose();

    await AppLogger.init(enabled: true, directory: directory);
    await AppLogger.dispose();

    expect(await logFile().readAsString(), contains('before the switch'));
  });

  test('keeps every line written in a tight loop', () async {
    await AppLogger.init(enabled: true, directory: directory);
    // Let the flush started by init get in flight, as it is in production
    // when error handlers log.
    await Future<void>.delayed(Duration.zero);
    for (var i = 0; i < 200; i++) {
      AppLogger.log('tight loop line $i');
    }
    await AppLogger.dispose();

    final contents = await logFile().readAsString();
    expect(contents, contains('tight loop line 0'));
    expect(contents, contains('tight loop line 199'));
  });

  test('keeps the errors the app already reports', () async {
    await AppLogger.init(enabled: true, directory: directory);
    recordError(
      Exception('extension catalogue failed'),
      source: 'fetchItemSources',
    );
    await AppLogger.dispose();

    final contents = await logFile().readAsString();
    expect(contents, contains('fetchItemSources'));
    expect(contents, contains('extension catalogue failed'));
  });
}
