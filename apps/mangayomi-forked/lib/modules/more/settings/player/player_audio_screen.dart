import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi_core/l10n/generated/app_localizations.dart';
import 'package:mangayomi_core/models/settings.dart';
import 'package:mangayomi/modules/more/settings/player/custom_button_screen.dart';
import 'package:mangayomi_core/modules/more/settings/player/providers/player_audio_state_provider.dart';
import 'package:mangayomi_core/modules/more/settings/player/providers/player_persistence_provider.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi_core/utils/extensions/build_context_extensions.dart';
import 'package:super_sliver_list/super_sliver_list.dart';
import 'package:mangayomi_core/utils/platform_utils.dart';

class PlayerAudioScreen extends ConsumerStatefulWidget {
  const PlayerAudioScreen({super.key});

  @override
  ConsumerState<PlayerAudioScreen> createState() => _PlayerAudioScreenState();
}

class _PlayerAudioScreenState extends ConsumerState<PlayerAudioScreen> {
  /// Shifts the audio against the picture, from -5 to +5 seconds, in 100ms
  /// steps. Kept for the next episodes.
  void _showAudioDelayDialog(int current) {
    var value = current;
    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(context.l10n.audio_delay),
          content: SizedBox(
            width: context.width(0.8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(value == 0 ? context.l10n.off : '$value ms'),
                Slider.adaptive(
                  min: -5000,
                  max: 5000,
                  divisions: 100,
                  value: value.toDouble(),
                  onChanged: (v) =>
                      setDialogState(() => value = (v / 100).round() * 100),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => setDialogState(() => value = 0),
              child: Text(context.l10n.reset),
            ),
            TextButton(
              onPressed: () {
                ref.read(audioDelayMsSettingProvider.notifier).set(value);
                Navigator.pop(dialogContext);
              },
              child: Text(context.l10n.ok),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final audioPreferredLang = ref.watch(audioPreferredLangStateProvider);
    final enableAudioPitchCorrection = ref.watch(
      enableAudioPitchCorrectionStateProvider,
    );
    final audioChannel = ref.watch(audioChannelStateProvider);
    final volumeBoostCap = ref.watch(volumeBoostCapStateProvider);
    final audioDelayMs = ref.watch(audioDelayMsSettingProvider);

    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.video_audio)),
      body: SingleChildScrollView(
        padding: pageInsets(context),
        child: Column(
          children: [
            ListTile(
              onTap: () => _showEditController(),
              title: Text(context.l10n.audio_preferred_languages),
              subtitle: Text(
                audioPreferredLang,
                style: TextStyle(fontSize: 11, color: context.secondaryColor),
              ),
            ),
            ListTile(
              onTap: () => _showAudioDelayDialog(audioDelayMs),
              title: Text(context.l10n.audio_delay),
              subtitle: Text(
                audioDelayMs == 0 ? context.l10n.off : '$audioDelayMs ms',
                style: TextStyle(fontSize: 11, color: context.secondaryColor),
              ),
            ),
            SwitchListTile(
              value: enableAudioPitchCorrection,
              title: Text(context.l10n.enable_audio_pitch_correction),
              subtitle: Text(
                context.l10n.enable_audio_pitch_correction_info,
                style: TextStyle(fontSize: 11, color: context.secondaryColor),
              ),
              onChanged: (value) {
                ref
                    .read(enableAudioPitchCorrectionStateProvider.notifier)
                    .set(value);
              },
            ),
            ListTile(
              onTap: () {
                final values = [
                  (AudioChannel.auto, "Auto"),
                  (AudioChannel.autoSafe, "Auto-safe"),
                  (AudioChannel.mono, "Mono"),
                  (AudioChannel.stereo, "Stereo"),
                  (AudioChannel.reverseStereo, "Reverse stereo"),
                ];
                showDialog(
                  context: context,
                  builder: (context) {
                    return AlertDialog(
                      title: Text(context.l10n.audio_channels),
                      content: SizedBox(
                        width: context.width(0.8),
                        child: RadioGroup(
                          groupValue: audioChannel,
                          onChanged: (value) {
                            ref
                                .read(audioChannelStateProvider.notifier)
                                .set(value!);
                            Navigator.pop(context);
                          },
                          child: SuperListView.builder(
                            shrinkWrap: true,
                            itemCount: values.length,
                            itemBuilder: (context, index) {
                              return RadioListTile(
                                dense: true,
                                contentPadding: const EdgeInsets.all(0),
                                value: values[index].$1,
                                title: Row(children: [Text(values[index].$2)]),
                              );
                            },
                          ),
                        ),
                      ),
                      actions: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () async {
                                Navigator.pop(context);
                              },
                              child: Text(
                                context.l10n.cancel,
                                style: TextStyle(color: context.primaryColor),
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                );
              },
              title: Text(context.l10n.audio_channels),
              subtitle: Text(
                audioChannel.name,
                style: TextStyle(fontSize: 11, color: context.secondaryColor),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.l10n.volume_boost_cap),
                  Text(
                    "$volumeBoostCap",
                    style: TextStyle(
                      fontSize: 11,
                      color: context.secondaryColor,
                    ),
                  ),
                  const SizedBox(height: 20),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 5.0,
                      ),
                    ),
                    child: Slider.adaptive(
                      min: 0,
                      max: 200,
                      value: volumeBoostCap.toDouble(),
                      onChanged: (value) {
                        HapticFeedback.vibrate();
                        ref
                            .read(volumeBoostCapStateProvider.notifier)
                            .set(value.toInt());
                      },
                      onChangeEnd: (value) {
                        ref
                            .read(volumeBoostCapStateProvider.notifier)
                            .set(value.toInt());
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditController() {
    final audioPreferredLang = ref.read(audioPreferredLangStateProvider);
    final langCodes = AppLocalizations.supportedLocales
        .map((e) => e.languageCode)
        .toList();
    bool isLangCodeError = false;
    final textController = TextEditingController(text: audioPreferredLang);
    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: Column(
                children: [
                  Text(context.l10n.audio_preferred_languages),
                  Text(
                    context.l10n.audio_preferred_languages_info,
                    style: TextStyle(
                      fontSize: 11,
                      color: context.secondaryColor,
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: context.width(0.8),
                child: CustomTextFormField(
                  controller: textController,
                  context: context,
                  isMissing: isLangCodeError,
                  val: (text) => setState(() {
                    isLangCodeError = text
                        .split(",")
                        .any((e) => !langCodes.contains(e));
                  }),
                  missing: (_) {},
                ),
              ),
              actions: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      child: Text(
                        context.l10n.cancel,
                        style: TextStyle(color: context.primaryColor),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        ref
                            .read(audioPreferredLangStateProvider.notifier)
                            .set(textController.text);
                        Navigator.pop(context);
                      },
                      child: Text(
                        context.l10n.ok,
                        style: TextStyle(color: context.primaryColor),
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }
}
