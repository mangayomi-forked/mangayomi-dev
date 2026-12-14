import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi_core/modules/more/providers/incognito_mode_state_provider.dart';
import 'package:mangayomi_core/repositories/settings_repository.dart';
import 'package:mangayomi_core/services/secure_screen.dart';

/// How the screen is kept out of screenshots and the app switcher.
final secureScreenStateProvider =
    NotifierProvider<SecureScreenState, SecureScreenMode>(
      SecureScreenState.new,
    );

class SecureScreenState extends Notifier<SecureScreenMode> {
  @override
  SecureScreenMode build() {
    final index = settingsRepository.current.secureScreen ?? 0;
    return SecureScreenMode.values[index.clamp(
      0,
      SecureScreenMode.values.length - 1,
    )];
  }

  void set(SecureScreenMode value) {
    state = value;
    settingsRepository.update((s) => s.secureScreen = value.index);
  }
}

/// Whether the screen is secure right now: see [isScreenSecure].
final secureScreenOnProvider = Provider<bool>(
  (ref) => isScreenSecure(
    ref.watch(secureScreenStateProvider),
    incognito: ref.watch(incognitoModeStateProvider),
  ),
);
