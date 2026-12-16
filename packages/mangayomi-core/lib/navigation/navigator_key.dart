import 'package:flutter/widgets.dart';

/// The one navigator key of the app.
///
/// The app hands it to its router, and non-widget code reaches the widget tree
/// through [navigatorKey] when a toast or an error report needs to open a
/// screen. It lives here so that such code does not have to import the app.
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
