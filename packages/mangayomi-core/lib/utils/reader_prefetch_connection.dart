import 'dart:developer' as developer;

import 'package:connectivity_plus/connectivity_plus.dart';

/// Whether background reader preloading is allowed on the current connection.
///
/// With [wifiOnly] off, preloading always runs. With it on, preloading runs
/// only on Wi-Fi or Ethernet; a clearly metered connection (mobile) skips it.
/// When connectivity cannot be determined, or the check fails, preloading is
/// allowed so reading is never blocked by a missing connectivity report; only
/// a clearly metered connection has to skip it.
Future<bool> canPrefetchReaderPages({required bool wifiOnly}) async {
  if (!wifiOnly) return true;
  try {
    final results = await Connectivity().checkConnectivity();
    if (results.contains(ConnectivityResult.wifi) ||
        results.contains(ConnectivityResult.ethernet)) {
      return true;
    }
    return !results.contains(ConnectivityResult.mobile);
  } catch (error, stackTrace) {
    developer.log(
      'reader prefetch connectivity check failed, allowing prefetch',
      name: 'mangayomi.reader',
      error: error,
      stackTrace: stackTrace,
    );
    return true;
  }
}
