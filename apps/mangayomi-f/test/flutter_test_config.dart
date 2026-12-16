import 'dart:async';
import 'dart:io';

import 'package:isar_community/isar.dart';

const _libraryNames = ['libisar.so', 'libisar.dylib', 'libisar.dll'];

bool _isarCorePresent() {
  for (final name in _libraryNames) {
    if (File('${Directory.current.path}${Platform.pathSeparator}$name')
        .existsSync()) {
      return true;
    }
  }
  return false;
}

Future<RandomAccessFile> _lockFile(File file) async {
  while (true) {
    final handle = await file.open(mode: FileMode.append);
    try {
      await handle.lock(FileLock.exclusive);
      return handle;
    } on FileSystemException {
      await handle.close();
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
  }
}

/// Downloads Isar's native core once per test run instead of letting every
/// test file race to write the same shared library on a fresh checkout.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final toolDir = Directory(
    '${Directory.current.path}${Platform.pathSeparator}.dart_tool',
  );
  await toolDir.create(recursive: true);
  final lock = await _lockFile(File(
    '${toolDir.path}${Platform.pathSeparator}isar_core_init.lock',
  ));
  try {
    if (!_isarCorePresent()) {
      final overrides = HttpOverrides.current;
      HttpOverrides.global = null;
      try {
        await Isar.initializeIsarCore(download: true);
      } finally {
        HttpOverrides.global = overrides;
      }
    }
  } finally {
    await lock.unlock();
    await lock.close();
  }
  await testMain();
}
