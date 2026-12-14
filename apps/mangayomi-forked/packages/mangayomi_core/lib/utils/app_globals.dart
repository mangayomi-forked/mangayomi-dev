/// Process-wide values the app creates at startup and the package reads.
///
/// Both stay nullable because they only exist when the platform or the user's
/// settings call for them: the WebView environment is Windows-only and is
/// created after the first frame, and the custom DNS address is empty until a
/// server is configured.
library;

import 'package:flutter_inappwebview/flutter_inappwebview.dart';

/// Windows WebView2 environment, created once after the window exists so COM
/// is initialised on a thread with a message pump. Null everywhere else.
WebViewEnvironment? webViewEnvironment;

/// DNS server address from settings, used to resolve host names directly
/// instead of through the system resolver. Null or empty means "use the
/// system resolver".
String? customDns;
