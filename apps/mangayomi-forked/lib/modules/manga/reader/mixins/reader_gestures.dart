import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:mangayomi/modules/more/settings/keyboard_shortcuts/key_bindings.dart';

/// Handler for keyboard shortcuts in the reader. Every key but the frame
/// steps and the list of shortcuts comes from the user's [bindings].
class ReaderKeyboardHandler {
  final VoidCallback? onEscape;
  final VoidCallback? onFullScreen;
  final VoidCallback? onPreviousPage;
  final VoidCallback? onNextPage;
  final VoidCallback? onNextChapter;
  final VoidCallback? onPreviousChapter;
  final VoidCallback? onToggleUI;
  final VoidCallback? onZoomIn;
  final VoidCallback? onZoomOut;
  final VoidCallback? onZoomReset;
  final KeyBindings bindings;
  final void Function(PointerSignalEvent)? onPointerSignal;

  const ReaderKeyboardHandler({
    this.onEscape,
    this.onFullScreen,
    this.onPreviousPage,
    this.onNextPage,
    this.onNextChapter,
    this.onPreviousChapter,
    this.onToggleUI,
    this.onZoomIn,
    this.onZoomOut,
    this.onZoomReset,
    this.bindings = defaultKeyBindings,
    this.onPointerSignal,
  });

  /// Runs [action] when it is set; the key counts as handled only then.
  bool _run(VoidCallback? action) {
    if (action == null) return false;
    action();
    return true;
  }

  /// Handles a key event and returns true if it was handled.
  bool handleKeyEvent(KeyEvent event, {bool isReverseHorizontal = false}) {
    if (event is! KeyDownEvent) return false;
    var key = event.logicalKey;
    // Right to left, the horizontal arrows turn the other way.
    if (isReverseHorizontal) {
      key = switch (key) {
        LogicalKeyboardKey.arrowLeft => LogicalKeyboardKey.arrowRight,
        LogicalKeyboardKey.arrowRight => LogicalKeyboardKey.arrowLeft,
        _ => key,
      };
    }
    // The keys exactly as held first (⇧ Space turns back), then the key on
    // its own, so a stray modifier (⇧ + on most layouts) still works.
    final shortcut =
        shortcutFor(
          bindings,
          KeyCombo.pressed(key),
          sameKindAs: ReaderShortcut.leave,
        ) ??
        shortcutFor(bindings, KeyCombo(key), sameKindAs: ReaderShortcut.leave);
    return _run(switch (shortcut) {
      ReaderShortcut.previousPage => onPreviousPage,
      ReaderShortcut.nextPage => onNextPage,
      ReaderShortcut.previousChapter => onPreviousChapter,
      ReaderShortcut.nextChapter => onNextChapter,
      ReaderShortcut.toggleBars => onToggleUI,
      ReaderShortcut.fullScreen => onFullScreen,
      ReaderShortcut.zoomIn => onZoomIn,
      ReaderShortcut.zoomOut => onZoomOut,
      ReaderShortcut.zoomReset => onZoomReset,
      ReaderShortcut.leave => onEscape,
      _ => null,
    });
  }

  /// Creates a KeyboardListener widget with this handler.
  Widget wrapWithKeyboardListener({
    required Widget child,
    bool isReverseHorizontal = false,
    FocusNode? focusNode,
  }) {
    return KeyboardListener(
      autofocus: true,
      focusNode: focusNode ?? FocusNode(),
      onKeyEvent: (event) =>
          handleKeyEvent(event, isReverseHorizontal: isReverseHorizontal),
      child: onPointerSignal == null
          ? child
          : Listener(onPointerSignal: onPointerSignal, child: child),
    );
  }
}
