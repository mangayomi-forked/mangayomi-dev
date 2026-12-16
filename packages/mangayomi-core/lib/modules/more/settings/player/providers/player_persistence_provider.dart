import 'package:mangayomi_core/modules/more/settings/player/providers/player_audio_state_provider.dart';
import 'package:mangayomi_core/modules/more/settings/player/providers/player_state_provider.dart';

/// Old-layout aliases for the newer shared player preference providers.
SubtitlesOnByDefaultStateProvider get subtitlesOnByDefaultProvider =>
    subtitlesOnByDefaultStateProvider;

RememberPlayerVolumeStateProvider get rememberPlayerVolumeProvider =>
    rememberPlayerVolumeStateProvider;

RememberPlayerBrightnessStateProvider get rememberPlayerBrightnessProvider =>
    rememberPlayerBrightnessStateProvider;

PlayerAudioDelayStateProvider get audioDelayMsSettingProvider =>
    playerAudioDelayStateProvider;
