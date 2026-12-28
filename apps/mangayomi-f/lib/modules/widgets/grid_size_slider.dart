import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi_core/models/manga.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi/modules/library/providers/library_state_provider.dart';

/// The per-media grid size setting: 0 lets the screen width decide, 1 to 7
/// fixes the number of covers per row. Shared by the Library display settings
/// and the source browser's display menu.
class GridSizeSlider extends ConsumerWidget {
  final ItemType itemType;

  /// Stacks the value under the slider for a dialog, instead of putting the
  /// label beside it as the settings sheet does.
  final bool compact;

  const GridSizeSlider({
    super.key,
    required this.itemType,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final gridSize =
        ref.watch(libraryGridSizeStateProvider(itemType: itemType)) ?? 0;
    final valueLabel = gridSize == 0
        ? l10n.default0
        : l10n.n_per_row(gridSize.toString());
    final notifier = ref.read(
      libraryGridSizeStateProvider(itemType: itemType).notifier,
    );
    final slider = SliderTheme(
      data: SliderTheme.of(context).copyWith(
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 5.0),
      ),
      child: Slider(
        min: 0.0,
        max: 7,
        divisions: 7,
        value: gridSize.toDouble(),
        onChanged: (value) {
          HapticFeedback.vibrate();
          notifier.set(value.toInt());
        },
        onChangeEnd: (value) => notifier.set(value.toInt(), end: true),
      ),
    );

    if (compact) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [Text(valueLabel), slider],
      );
    }

    return Padding(
      padding: const EdgeInsets.only(left: 8, right: 8, top: 10),
      child: Row(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [Text(l10n.grid_size), Text(valueLabel)],
            ),
          ),
          Flexible(flex: 7, child: slider),
        ],
      ),
    );
  }
}

/// Opens the grid size control over the current screen. Changes apply to the
/// grid behind the dialog at once and are saved when the slider is released.
Future<void> showGridSizeDialog(BuildContext context, ItemType itemType) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(dialogContext.l10n.grid_size),
      content: GridSizeSlider(itemType: itemType, compact: true),
    ),
  );
}
