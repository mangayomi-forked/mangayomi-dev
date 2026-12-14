import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi_core/repositories/settings_repository.dart';

/// Whether an episode starts with a subtitle track on, on by default.
///
/// Hand-written rather than generated: the provider generator is not run on
/// this branch.
class SubtitlesOnByDefaultNotifier extends Notifier<bool> {
  @override
  bool build() => settingsRepository.current.subtitlesOnByDefault ?? true;

  void set(bool value) {
    state = value;
    settingsRepository.update((s) => s.subtitlesOnByDefault = value);
  }
}

final subtitlesOnByDefaultProvider =
    NotifierProvider<SubtitlesOnByDefaultNotifier, bool>(
      SubtitlesOnByDefaultNotifier.new,
    );

/// Whether each episode starts at the last one's volume.
class RememberPlayerVolumeNotifier extends Notifier<bool> {
  @override
  bool build() => settingsRepository.current.rememberPlayerVolume ?? false;

  void set(bool value) {
    state = value;
    settingsRepository.update((s) => s.rememberPlayerVolume = value);
  }
}

final rememberPlayerVolumeProvider =
    NotifierProvider<RememberPlayerVolumeNotifier, bool>(
      RememberPlayerVolumeNotifier.new,
    );

/// Whether each episode starts at the brightness the player's gestures left.
class RememberPlayerBrightnessNotifier extends Notifier<bool> {
  @override
  bool build() => settingsRepository.current.rememberPlayerBrightness ?? false;

  void set(bool value) {
    state = value;
    settingsRepository.update((s) => s.rememberPlayerBrightness = value);
  }
}

final rememberPlayerBrightnessProvider =
    NotifierProvider<RememberPlayerBrightnessNotifier, bool>(
      RememberPlayerBrightnessNotifier.new,
    );

/// The audio delay in milliseconds, kept from one episode to the next.
class AudioDelayMsNotifier extends Notifier<int> {
  @override
  int build() => settingsRepository.current.audioDelayMs ?? 0;

  void set(int value) {
    state = value;
    settingsRepository.update((s) => s.audioDelayMs = value);
  }
}

final audioDelayMsSettingProvider = NotifierProvider<AudioDelayMsNotifier, int>(
  AudioDelayMsNotifier.new,
);
