import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:mangayomi_core/utils/desktop_window.dart';
import 'package:mangayomi_core/utils/platform_utils.dart';

void restoreSystemUI() => SystemChrome.setEnabledSystemUIMode(
  SystemUiMode.manual,
  overlays: SystemUiOverlay.values,
);

/// Puts the desktop app window into or out of full screen, if there is one.
///
/// No-op on mobile and before the native window exists.
void setDesktopFullScreen(bool value) {
  if (!isDesktop) return;
  desktopWindow?.isFullScreen = value;
}

/// A reader or player route that takes the desktop window full screen as it
/// opens and gives it back as soon as it starts closing.
///
/// Entering after the first frame of the route, instead of after chapter or
/// stream setup, keeps the window from showing windowed first and jumping to
/// full screen later. Leaving when the pop begins, instead of in
/// [State.dispose] which runs after the exit transition, keeps the previous
/// screen from appearing inside a still full-screen window.
class DesktopFullScreenScope extends StatefulWidget {
  const DesktopFullScreenScope({
    super.key,
    required this.enterFullScreen,
    required this.child,
    this.keepFullScreenOnPop,
    this.onEnterFullScreen,
    this.onExitFullScreen,
  });

  /// Whether this route should take the window full screen when it opens.
  /// Read once, when the scope mounts.
  final bool enterFullScreen;

  /// Whether this route is being replaced (next chapter or episode), in which
  /// case full screen is kept for the replacement route.
  final bool Function()? keepFullScreenOnPop;

  /// Called after the route's window has been taken full screen.
  final VoidCallback? onEnterFullScreen;

  /// Called when the route starts closing and the window has been restored.
  final VoidCallback? onExitFullScreen;

  final Widget child;

  @override
  State<DesktopFullScreenScope> createState() => _DesktopFullScreenScopeState();
}

class _DesktopFullScreenScopeState extends State<DesktopFullScreenScope> {
  @override
  void initState() {
    super.initState();
    if (!isDesktop || !widget.enterFullScreen) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setDesktopFullScreen(true);
      widget.onEnterFullScreen?.call();
    });
  }

  void _onPopInvokedWithResult(bool didPop, Object? result) {
    if (!didPop || !isDesktop) return;
    if (widget.keepFullScreenOnPop?.call() ?? false) return;
    setDesktopFullScreen(false);
    widget.onExitFullScreen?.call();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: _onPopInvokedWithResult,
      child: widget.child,
    );
  }
}
