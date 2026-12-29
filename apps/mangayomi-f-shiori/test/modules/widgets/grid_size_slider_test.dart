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
    directory = Directory.systemTemp.createTempSync('grid_size_slider');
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

  Widget host(Widget child) => ProviderScope(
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
      home: Scaffold(body: child),
    ),
  );

  testWidgets('a grid size change updates and persists', (tester) async {
    await tester.pumpWidget(
      host(const GridSizeSlider(itemType: ItemType.manga)),
    );
    expect(find.text('Default'), findsOneWidget);

    final slider = tester.widget<Slider>(find.byType(Slider));
    slider.onChanged!(4);
    slider.onChangeEnd!(4);
    await tester.pumpAndSettle();

    expect(find.text('4 per row'), findsOneWidget);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(GridSizeSlider)),
    );
    expect(
      container.read(libraryGridSizeStateProvider(itemType: ItemType.manga)),
      4,
    );
    await settingsRepository.transaction(() {});
    expect(settingsRepository.current.mangaGridSize, 4);
    expect(settingsRepository.current.mangaHomeGridSize, isNull);
  });

  testWidgets('the sheet carries the same slider', (tester) async {
    await tester.pumpWidget(
      host(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showGridSizeSheet(context, ItemType.manga),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.byType(ShioriSliderRow), findsOneWidget);
    expect(find.text('Grid size'), findsOneWidget);
    expect(find.byType(Slider), findsOneWidget);
  });
}
