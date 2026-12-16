import 'dart:io';

import 'package:flutter/services.dart';
import 'package:mangayomi_core/utils/error_toast.dart';

/// Secure screen settings: never, only in incognito mode, always.
enum SecureScreenMode { never, incognito, always }

/// Whether the screen is kept out of screenshots and the app switcher, for
/// [mode], with incognito mode [incognito].
bool isScreenSecure(SecureScreenMode mode, {required bool incognito}) =>
    switch (mode) {
      SecureScreenMode.never => false,
      SecureScreenMode.incognito => incognito,
      SecureScreenMode.always => true,
    };

/// Keeps the app's window out of screenshots, screen recordings and the
/// app switcher's preview, on Android.
///
/// Both builds of the app register the channel under their own id, so both
/// names are tried in turn and the one the running build answers is used.
abstract final class SecureScreen {
  static const _channels = [
    'com.mangayomi.shiori.secure_screen',
    'com.mangayomi.forked.secure_screen',
    'com.kodjodevf.mangayomi.secure_screen',
  ];

  static bool _secure = false;

  static Future<void> apply(bool secure) async {
    if (!Platform.isAndroid || secure == _secure) return;
    _secure = secure;
    for (final name in _channels) {
      try {
        await MethodChannel(name).invokeMethod('set', secure);
        return;
      } on MissingPluginException {
        // Not this build's channel: try the other one.
      } catch (e, s) {
        recordError(e, stack: s, source: 'secure_screen');
        return;
      }
    }
  }
}
