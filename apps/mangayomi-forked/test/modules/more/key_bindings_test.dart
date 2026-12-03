import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mangayomi/modules/more/settings/keyboard_shortcuts/key_bindings.dart';

void main() {
  group('key bindings', () {
    test('a combo survives being saved and read back', () {
      const combo = KeyCombo(LogicalKeyboardKey.keyB, control: true);
      final decoded = KeyCombo.decode(combo.encode())!;
      expect(decoded, equals(combo));
      expect(decoded.label, 'Ctrl B');
    });

    test('only the changed keys are saved', () {
      final saved = encodeKeyBindings(defaultKeyBindings);
      expect(saved, isEmpty);

      final changed = {
        ...defaultKeyBindings,
        PlayerShortcut.mute: [
          const KeyCombo(LogicalKeyboardKey.keyB, control: true),
        ],
      };
      expect(encodeKeyBindings(changed), ['player.mute=c+98']);
      expect(
        resolveKeyBindings(encodeKeyBindings(changed))[PlayerShortcut.mute],
        [const KeyCombo(LogicalKeyboardKey.keyB, control: true)],
      );
    });

    test('a damaged entry falls back to the default', () {
      final bindings = resolveKeyBindings(['nonsense', 'player.mute=oops']);
      expect(
        bindings[PlayerShortcut.mute],
        defaultKeyBindings[PlayerShortcut.mute],
      );
    });

    test('a taken key is found among the same screen only', () {
      const space = KeyCombo(LogicalKeyboardKey.space);
      expect(
        shortcutFor(
          defaultKeyBindings,
          space,
          sameKindAs: ReaderShortcut.previousPage,
        ),
        ReaderShortcut.nextPage,
      );
      expect(
        shortcutFor(defaultKeyBindings, space, sameKindAs: PlayerShortcut.mute),
        PlayerShortcut.playPause,
      );
    });

    test('every shortcut the settings screen lists has a key', () {
      for (final shortcut in [
        ...ReaderShortcut.values,
        ...PlayerShortcut.values,
      ]) {
        expect(defaultKeyBindings[shortcut], isNotEmpty, reason: '$shortcut');
      }
    });
  });
}
