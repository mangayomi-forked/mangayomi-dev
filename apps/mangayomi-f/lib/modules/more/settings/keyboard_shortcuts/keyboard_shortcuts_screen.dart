import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi/modules/more/settings/keyboard_shortcuts/key_bindings.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi_core/utils/platform_utils.dart';

/// The reader's and the player's keys, each rebound in place: tap a row,
/// press the keys, and the row shows them.
class KeyboardShortcutsScreen extends ConsumerStatefulWidget {
  const KeyboardShortcutsScreen({super.key});

  @override
  ConsumerState<KeyboardShortcutsScreen> createState() =>
      _KeyboardShortcutsScreenState();
}

class _KeyboardShortcutsScreenState
    extends ConsumerState<KeyboardShortcutsScreen> {
  final _focus = FocusNode();
  Enum? _listening;
  String? _error;

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _listen(Enum? shortcut) {
    setState(() {
      _listening = shortcut;
      _error = null;
    });
    if (shortcut != null) _focus.requestFocus();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    final shortcut = _listening;
    if (shortcut == null) return KeyEventResult.ignored;
    // Flutter synthesizes lock-key events (NumLock on Linux) to sync their
    // state on the first key the app sees; those were never pressed. A
    // modifier waits for the key it is held with.
    final combo = KeyCombo.pressed(event.logicalKey);
    if (event is KeyDownEvent && !event.synthesized && !combo.isModifier) {
      final taken = shortcutFor(
        ref.read(keyBindingsStateProvider),
        combo,
        sameKindAs: shortcut,
      );
      if (taken == null || taken == shortcut) {
        ref.read(keyBindingsStateProvider.notifier).set(shortcut, [combo]);
        _listen(null);
      } else {
        setState(() => _error = 'Already used by: ${shortcutLabel(taken)}');
      }
    }
    // Every key is swallowed while listening, Esc included, so it can be
    // bound like any other and doesn't leave the screen.
    return KeyEventResult.handled;
  }

  Widget _keyCap(String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      border: Border.all(color: Theme.of(context).dividerColor),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(label, style: const TextStyle(fontSize: 12)),
  );

  Widget _row(Enum shortcut) {
    final bindings = ref.watch(keyBindingsStateProvider);
    final keys = bindings[shortcut]!;
    final listening = _listening == shortcut;
    return ListTile(
      title: Text(shortcutLabel(shortcut)),
      subtitle: listening ? Text(_error ?? 'Press a key…') : null,
      onTap: () => _listen(listening ? null : shortcut),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!listening && !isDefaultBinding(shortcut, keys))
            IconButton(
              tooltip: l10nLocalizations(context)!.reset,
              icon: const Icon(Icons.undo_rounded),
              onPressed: () =>
                  ref.read(keyBindingsStateProvider.notifier).reset(shortcut),
            ),
          if (listening)
            _keyCap('…')
          else
            for (final key in keyLabels(keys))
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: _keyCap(key),
              ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nLocalizations(context)!;
    Widget section(String title, Iterable<Enum> shortcuts) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(title, style: Theme.of(context).textTheme.titleSmall),
        ),
        for (final shortcut in shortcuts)
          if (defaultKeyBindings.containsKey(shortcut)) _row(shortcut),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Keyboard shortcuts'),
        actions: [
          IconButton(
            tooltip: 'Reset all shortcuts',
            icon: const Icon(Icons.restart_alt_rounded),
            onPressed: () {
              _listen(null);
              ref.read(keyBindingsStateProvider.notifier).resetAll();
            },
          ),
        ],
      ),
      body: Focus(
        focusNode: _focus,
        onKeyEvent: _onKey,
        child: ListView(
          padding: const EdgeInsets.only(
            bottom: 16,
          ).add(pageInsets(context)),
          children: [
            section(l10n.player, PlayerShortcut.values),
            section(l10n.reader, ReaderShortcut.values),
          ],
        ),
      ),
    );
  }
}
