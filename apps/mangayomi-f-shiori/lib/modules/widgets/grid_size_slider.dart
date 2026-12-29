import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi_core/models/manga.dart';
import 'package:mangayomi_core/modules/library/providers/library_state_provider.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:shiori/shiori.dart';

/// Which grid a size control edits: the library's own grid or the source
/// browser's grid. The two settings are kept separate.
enum GridSizeScope { library, sourceBrowser }

/// The per-media grid size setting: 0 lets the screen width decide, 1 to 7
/// fixes the number of covers per row. Shared by the Library display settings
/// and the source browser's display menu.
class GridSizeSlider extends ConsumerWidget {
  final ItemType itemType;
  final GridSizeScope scope;
  const GridSizeSlider({
    super.key,
    required this.itemType,
    this.scope = GridSizeScope.library,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSourceBrowser = scope == GridSizeScope.sourceBrowser;
    final gridSize =
        (isSourceBrowser
            ? ref.watch(mangaHomeGridSizeStateProvider(itemType: itemType))
            : ref.watch(libraryGridSizeStateProvider(itemType: itemType))) ??
        0;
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

    return ShioriSliderRow(
      title: context.l10n.grid_size,
      value: gridSize.toDouble(),
      min: 0,
      max: 7,
      divisions: 7,
      // 0 lets the screen width decide.
      valueLabel: (v) => v == 0
          ? context.l10n.default0
          : context.l10n.n_per_row(v.round().toString()),
      onChanged: (v) => setGridSize(v.round()),
      onChangeEnd: (v) => setGridSize(v.round(), end: true),
    );
  }
}

/// Opens the grid size control in a Shiori sheet over the current screen.
Future<void> showGridSizeSheet(
  BuildContext context,
  ItemType itemType, {
  GridSizeScope scope = GridSizeScope.library,
}) {
  return showShioriSheet<void>(
    context,
    builder: (_) => Padding(
      padding: const EdgeInsets.only(bottom: ShioriSpace.s16),
      child: GridSizeSlider(itemType: itemType, scope: scope),
    ),
  );
}
