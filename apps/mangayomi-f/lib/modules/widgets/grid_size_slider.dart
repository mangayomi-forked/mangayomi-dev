import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi_core/models/manga.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi/modules/library/providers/library_state_provider.dart';

/// Which grid a size control edits: the library's own grid or the source
/// browser's grid. The two settings are kept separate.
enum GridSizeScope { library, sourceBrowser }

/// The per-media grid size setting: 0 lets the screen width decide, 1 to 7
/// fixes the number of covers per row. Shared by the Library display settings
/// and the source browser's display menu.
class GridSizeSlider extends ConsumerWidget {
  final ItemType itemType;

  /// Stacks the value under the slider for a dialog, instead of putting the
  /// label beside it as the settings sheet does.
  final bool compact;

  /// The screen whose grid this control edits.
  final GridSizeScope scope;

  const GridSizeSlider({
    super.key,
    required this.itemType,
    this.compact = false,
    this.scope = GridSizeScope.library,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final isSourceBrowser = scope == GridSizeScope.sourceBrowser;
    final gridSize =
        (isSourceBrowser
            ? ref.watch(mangaHomeGridSizeStateProvider(itemType: itemType))
            : ref.watch(libraryGridSizeStateProvider(itemType: itemType))) ??
        0;
    final valueLabel = gridSize == 0
        ? l10n.default0
        : l10n.n_per_row(gridSize.toString());
    void setGridSize(int value, {bool end = false}) {
      if (isSourceBrowser) {
        ref
            .read(mangaHomeGridSizeStateProvider(itemType: itemType).notifier)
            .set(value, end: end);
      } else {
        ref
            .read(libraryGridSizeStateProvider(itemType: itemType).notifier)
            .set(value, end: end);
      }
    }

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
          setGridSize(value.toInt());
        },
        onChangeEnd: (value) => setGridSize(value.toInt(), end: true),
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
Future<void> showGridSizeDialog(
  BuildContext context,
  ItemType itemType, {
  GridSizeScope scope = GridSizeScope.library,
}) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(dialogContext.l10n.grid_size),
      content: GridSizeSlider(
        itemType: itemType,
        compact: true,
        scope: scope,
      ),
    ),
  );
}
