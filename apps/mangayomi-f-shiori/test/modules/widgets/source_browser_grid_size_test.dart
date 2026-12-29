import 'dart:io';

import 'package:flex_color_scheme/flex_color_scheme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:mangayomi_core/database/isar.dart';
import 'package:mangayomi_core/l10n/app_delegates.dart';
import 'package:mangayomi_core/l10n/generated/app_localizations.dart';
import 'package:mangayomi_core/models/manga.dart';
import 'package:mangayomi_core/models/settings.dart';
import 'package:mangayomi_core/models/source.dart';
import 'package:mangayomi_core/modules/library/providers/library_state_provider.dart';
import 'package:mangayomi_core/repositories/settings_repository.dart';
import 'package:mangayomi/modules/widgets/grid_size_slider.dart';
import 'package:shiori/shiori.dart';

void main() {
  late Directory directory;

  setUpAll(() async {
    await Isar.initializeIsarCore(download: true);
  });

  setUp(() async {
    directory = Directory.systemTemp.createTempSync('source_grid_size');
    isar = await Isar.open(
      [SettingsSchema, SourceSchema],
      directory: directory.path,
      name: 'grid_${directory.path.hashCode}',
    );
    isar.writeTxnSync(
      () => isar.settings.putSync(Settings()..mangaGridSize = 0),
    );
  });

  tearDown(() async {
    await isar.close(deleteFromDisk: true);
    if (directory.existsSync()) directory.deleteSync(recursive: true);
  });

  testWidgets('source browser grid size is independent from the library', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: buildShioriTheme(
            brightness: Brightness.dark,
            colors: FlexColor.schemesList[2].dark,
            tintSurfaces: false,
            blendLevel: 10,
            density: ShioriDensity.phone,
          ),
          home: const Scaffold(
            body: GridSizeSlider(
              itemType: ItemType.manga,
              scope: GridSizeScope.sourceBrowser,
            ),
          ),
        ),
      ),
    );

    final slider = tester.widget<Slider>(find.byType(Slider));
    slider.onChanged!(5);
    slider.onChangeEnd!(5);
    await tester.pumpAndSettle();

    expect(find.text('5 per row'), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(GridSizeSlider)),
    );
    expect(
      container.read(mangaHomeGridSizeStateProvider(itemType: ItemType.manga)),
      5,
    );
    await settingsRepository.transaction(() {});
    expect(settingsRepository.current.mangaHomeGridSize, 5);
    expect(settingsRepository.current.mangaGridSize, 0);
  });
}
