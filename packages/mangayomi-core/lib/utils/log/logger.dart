import 'dart:collection';
import 'dart:io';

import 'package:mangayomi_core/providers/storage_provider.dart';
import 'package:mangayomi_core/repositories/settings_repository.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

/// The verbose log behind the "Enable logging" switch.
///
/// One file, appended across launches, at [location]. Nothing is written while
/// the switch is off.
class AppLogger {
  static const fileName = 'logs.txt';
  static const _maxBytes = 100 * 1024;

  static String? _path;
  static IOSink? _sink;
  static bool _busy = false;
  static bool _closing = false;

  // Lines are written and flushed one at a time by a single drain: the sink
  // throws "StreamSink is bound to a stream" when add and flush overlap.
  static final Queue<String> _queue = Queue<String>();
  static Future<void>? _draining;

  // Startup errors are raised before the settings are read, so they are held
  // here until init decides whether to write them. Bounded so a disabled
  // logger cannot grow without limit.
  static const _maxPending = 200;
  static final List<String> _pending = [];

  /// Where the log is written, or null before the directory is known.
  static String? get filePath => _path;

  /// Resolves [filePath] so the About screen can show it before the switch is
  /// turned on. Once the writer is running its own file is the answer.
  static Future<String?> location() async {
    final known = _path;
    if (known != null) return known;
    final directory = await _defaultDirectory();
    if (directory == null) return null;
    return _path = path.join(directory.path, fileName);
  }

  /// Starts the writer.
  ///
  /// [enabled] is the value the switch was just set to. When it is null the
  /// saved setting decides. Re-reading the setting here is what kept the log
  /// empty: the switch persists the flag through a queued database write, so
  /// the writer could read the previous value and stay off for the whole
  /// session while the switch showed on.
  ///
  /// [directory] is a test seam; production callers leave it null and the log
  /// goes to [location], falling back to the app's private directory when the
  /// documents directory is not writable.
  static Future<void> init({bool? enabled, Directory? directory}) async {
    if (_sink != null || _busy) return;
    _busy = true;
    try {
      final on =
          enabled ??
          (await settingsRepository.currentAsync)?.enableLogs ??
          false;
      if (!on) {
        _pending.clear();
        return;
      }
      final candidates = <Directory>[
        ?directory,
        ?await _defaultDirectory(),
        ?await _supportDirectory(),
      ];
      for (final candidate in candidates) {
        if (await _open(candidate)) break;
      }
      // Keep the buffered lines when nothing could be opened: a later toggle
      // can still write them.
      if (_sink == null) return;

      for (final line in _pending) {
        _write(line);
      }
      _pending.clear();

      log('\n\nLogger initialized\n\n');
    } finally {
      _busy = false;
    }
  }

  static void log(String message, {LogLevel logLevel = LogLevel.info}) {
    final now = DateTime.now();
    final timestamp =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year.toString().padLeft(4, '0')} '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}:${now.second.toString().padLeft(2, '0')}';

    final logMessage = '[$timestamp][${logLevel.toString()}] $message';
    if (_sink == null || _closing) {
      if (_pending.length >= _maxPending) _pending.removeAt(0);
      _pending.add(logMessage);
      return;
    }
    _write(logMessage);
  }

  static void _write(String line) {
    if (_closing) return;
    final sink = _sink;
    if (sink == null) return;
    _queue.add(line);
    _draining ??= _drain(sink);
  }

  static Future<void> _drain(IOSink sink) async {
    try {
      while (_queue.isNotEmpty) {
        if (!identical(_sink, sink)) break;
        final line = _queue.removeFirst();
        sink.writeln(line);
        // Flushed per line: on desktop the process ends without running
        // dispose(), so anything still buffered would be lost with the
        // session it describes.
        await sink.flush();
      }
    } catch (_) {
      // A broken sink must not turn logging into an error loop: drop the
      // queued lines and detach it.
      if (identical(_sink, sink)) {
        _queue.clear();
        _sink = null;
        try {
          await sink.close();
        } catch (_) {}
      }
    } finally {
      _draining = null;
      final current = _sink;
      if (!_closing &&
          current != null &&
          !identical(current, sink) &&
          _queue.isNotEmpty) {
        _draining = _drain(current);
      }
    }
  }

  static Future<void> dispose() async {
    final sink = _sink;
    if (sink == null || _busy) return;
    _busy = true;
    _closing = true;
    try {
      final draining = _draining;
      if (draining != null) await draining;
      if (identical(_sink, sink)) await sink.close();
    } catch (_) {
      // Everything logged is already on disk from the per-line flush.
    } finally {
      _sink = null;
      _queue.clear();
      _closing = false;
      _busy = false;
    }
  }

  static Future<bool> _open(Directory directory) async {
    final file = File(path.join(directory.path, fileName));
    IOSink? sink;
    try {
      await file.parent.create(recursive: true);
      if (await file.exists() && await file.length() > _maxBytes) {
        await file.delete();
      }
      sink = file.openWrite(mode: FileMode.append);
      // Opening alone does not prove the directory is writable; this does.
      await sink.flush();
    } catch (_) {
      try {
        await sink?.close();
      } catch (_) {}
      return false;
    }
    _sink = sink;
    _path = file.path;
    return true;
  }

  /// The documents directory, or null when the platform cannot name one.
  static Future<Directory?> _defaultDirectory() async {
    try {
      return await StorageProvider().getDefaultDirectory();
    } catch (_) {
      return null;
    }
  }

  /// App-private fallback, always writable where documents is not: Android
  /// without all-files access, macOS without Documents access, a sandbox.
  static Future<Directory?> _supportDirectory() async {
    try {
      return await getApplicationSupportDirectory();
    } catch (_) {
      return null;
    }
  }
}

enum LogLevel {
  debug,
  info,
  warning,
  error;

  @override
  String toString() {
    switch (this) {
      case LogLevel.debug:
        return 'DEBUG';
      case LogLevel.info:
        return 'INFO';
      case LogLevel.warning:
        return 'WARNING';
      case LogLevel.error:
        return 'ERROR';
    }
  }
}
