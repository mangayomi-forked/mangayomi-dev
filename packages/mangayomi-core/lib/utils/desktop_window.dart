import 'package:window_manager/window_manager.dart';

/// The desktop app window, or null when there is none yet (mobile, tests, or
/// startup before the native window exists).
///
/// [WindowManager.getCurrent] prefers the active window and, on Windows, the
/// process's windows; falling back to the first managed window covers the
/// startup case where the app window is still hidden.
Window? get desktopWindow {
  final manager = WindowManager.instance;
  final current = manager.getCurrent();
  if (current != null) return current;
  final windows = manager.getAll();
  return windows.isEmpty ? null : windows.first;
}
