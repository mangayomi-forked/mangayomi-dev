import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:mangayomi/l10n/app_delegates.dart';
import 'package:mangayomi/l10n/generated/app_localizations.dart';
import 'package:mangayomi/main.dart' as app;
import 'package:mangayomi/models/manga.dart';
import 'package:mangayomi/models/settings.dart';
import 'package:mangayomi/models/source.dart';
import 'package:mangayomi/modules/browse/extension/extension_screen.dart';
import 'package:mangayomi/modules/more/settings/browse/providers/browse_state_provider.dart';
import 'package:mangayomi/services/fetch_item_sources.dart';

final _repo = Repo(
  name: 'Curated extensions',
  jsonUrl: 'https://example.test/index.json',
);

void main() {
  late Directory databaseDirectory;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final overrides = HttpOverrides.current;
    HttpOverrides.global = null;
    try {
      await Isar.initializeIsarCore(download: true);
    } finally {
      HttpOverrides.global = overrides;
    }
  });

  setUp(() async {
    databaseDirectory = await Directory.systemTemp.createTemp(
      'mangayomi-extensions-',
    );
    app.isar = await Isar.open(
      [SettingsSchema, SourceSchema],
      directory: databaseDirectory.path,
      name: 'extensions_${databaseDirectory.path.hashCode}',
    );
    // The app reads its settings row by id.
    app.isar.writeTxnSync(() => app.isar.settings.putSync(Settings()..id = 227));
  });

  tearDown(() async {
    await app.isar.close(deleteFromDisk: true);
    if (await databaseDirectory.exists()) {
      await databaseDirectory.delete(recursive: true);
    }
  });

  Source listing(int id, String name, {String lang = 'en'}) =>
      Source(id: id, name: name, lang: lang, version: '1.0.0')
        ..versionLast = '1.0.0'
        ..itemType = ItemType.manga
        ..repo = _repo;

  Future<void> pumpScreen(WidgetTester tester, ItemType itemType) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          extensionsRepoStateProvider(itemType).overrideWith(_RepoState.new),
          // The fetch itself is not what this screen renders; keep it off the
          // network.
          fetchItemSourcesListProvider(
            id: null,
            reFresh: false,
            itemType: itemType,
          ).overrideWith((ref) async {}),
        ],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ExtensionScreen(query: '', itemType: itemType),
          ),
        ),
      ),
    );
    // A row carries a cover image, whose loading spinner never finishes in a
    // test, so the tree never settles. Pump a bounded number of frames instead.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('lists what the repository offers', (tester) async {
    app.isar.writeTxnSync(
      () => app.isar.sources.putAllSync([
        listing(1, 'Alpha'),
        listing(2, 'Beta', lang: 'ja'),
      ]),
    );

    await pumpScreen(tester, ItemType.manga);

    expect(find.text('Alpha'), findsOneWidget);
    expect(find.text('Beta'), findsOneWidget);
  });

  testWidgets('says so when there is nothing to list', (tester) async {
    await pumpScreen(tester, ItemType.anime);

    expect(find.text('No result'), findsOneWidget);
  });
}

class _RepoState extends ExtensionsRepoState {
  @override
  List<Repo> build(ItemType itemType) => [_repo];
}
