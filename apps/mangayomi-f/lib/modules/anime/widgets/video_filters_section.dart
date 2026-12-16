import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi/modules/anime/providers/state_provider.dart';
import 'package:mangayomi/modules/anime/utils/video_filters.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';

/// The player settings sheet's picture adjustments: one slider per
/// [VideoFilter], applied to the video as it moves through [onApply] and kept
/// for the next episodes.
class VideoFiltersSection extends ConsumerWidget {
  /// The adjustments this player's output can show; the others are left out.
  final List<VideoFilter> available;
  final void Function(VideoFilter filter, int value) onApply;

  const VideoFiltersSection({
    super.key,
    required this.available,
    required this.onApply,
  });

  static String label(BuildContext context, VideoFilter filter) =>
      switch (filter) {
        VideoFilter.brightness => context.l10n.brightness,
        VideoFilter.contrast => context.l10n.contrast,
        VideoFilter.saturation => context.l10n.saturation,
        VideoFilter.gamma => context.l10n.gamma,
        VideoFilter.hue => context.l10n.hue,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filters = ref.watch(videoFiltersStateProvider);
    final notifier = ref.read(videoFiltersStateProvider.notifier);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      child: Column(
        children: [
          for (final filter in available)
            _FilterSlider(
              label: label(context, filter),
              value: filters[filter]!,
              onChanged: (value) {
                notifier.set(filter, value);
                onApply(filter, value);
              },
            ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: TextButton(
                onPressed: available.every((filter) => filters[filter] == 0)
                    ? null
                    : () {
                        notifier.reset();
                        for (final filter in available) {
                          onApply(filter, 0);
                        }
                      },
                child: Text(context.l10n.reset),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterSlider extends StatelessWidget {
  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  const _FilterSlider({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: (textTheme.bodyMedium ?? const TextStyle()).copyWith(
                fontSize: 13,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 3,
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 8),
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              ),
              child: Slider(
                value: value.toDouble(),
                min: VideoFilter.min.toDouble(),
                max: VideoFilter.max.toDouble(),
                divisions: VideoFilter.max - VideoFilter.min,
                onChanged: (v) => onChanged(v.round()),
              ),
            ),
          ),
          SizedBox(
            width: 36,
            child: Text(
              '$value',
              textAlign: TextAlign.end,
              style: (textTheme.labelMedium ?? const TextStyle()).copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Applies the picture adjustments over whatever was painted beneath it, for
/// a software output, where mpv leaves them out. Sits between the video and
/// its controls, so the controls keep their colours.
class SoftwareVideoFilterLayer extends ConsumerWidget {
  const SoftwareVideoFilterLayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matrix = softwareVideoFilterMatrix(
      ref.watch(videoFiltersStateProvider),
    );
    if (matrix == null) return const SizedBox.shrink();
    return IgnorePointer(
      child: ClipRect(
        child: BackdropFilter(
          filter: ColorFilter.matrix(matrix),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}
