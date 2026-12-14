import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:isar_community/isar.dart';
import 'package:mangayomi/main.dart' as app;
import 'package:mangayomi_core/models/manga.dart';
import 'package:mangayomi_core/models/settings.dart';
import 'package:mangayomi_core/models/source.dart';
import 'package:mangayomi_core/services/extension_update.dart';
import 'package:mangayomi_core/services/fetch_sources_list.dart';

final _origin = Repo(name: 'Origin', jsonUrl: 'https://origin.test/index.json');
final _fork = Repo(name: 'Fork', jsonUrl: 'https://fork.test/index.json');
final _other = Repo(name: 'Other', jsonUrl: 'https://other.test/index.json');

Source _installed({
  String version = '1.0.0',
  Repo? repo,
  Repo? updateRepo,
  String? versionLast,
}) => Source(
  id: 1,
  version: version,
  versionLast: versionLast ?? version,
)
  ..isAdded = true
  ..isLocal = false
  ..sourceCode = 'code'
  ..itemType = ItemType.manga
  ..repo = repo
  ..updateRepo = updateRepo;

ExtensionOffer _offer(Repo repo, String version) =>
    ExtensionOffer(repo, Source(id: 1, version: version));

void main() {
  group('choosing the update', () {
    test('none when nothing is newer', () {
      expect(
        chooseUpdate(_installed(repo: _origin), [
          _offer(_origin, '1.0.0'),
          _offer(_fork, '0.9.0'),
        ]),
        isNull,
      );
    });

    test('the origin\'s, whenever it has one, over a newer fork', () {
      final picked = chooseUpdate(_installed(repo: _origin), [
        _offer(_fork, '3.0.0'),
        _offer(_origin, '1.1.0'),
      ]);
      expect(picked!.repo, _origin);
      expect(picked.listing.version, '1.1.0');
    });

    test('another repository\'s newest when the origin has nothing newer', () {
      final picked = chooseUpdate(_installed(repo: _origin), [
        _offer(_origin, '1.0.0'),
        _offer(_fork, '1.2.0'),
        _offer(_other, '1.10.0'),
      ]);
      expect(picked!.repo, _other);
    });

    test('with no known origin, the newest anywhere', () {
      final picked = chooseUpdate(_installed(), [
        _offer(_origin, '1.1.0'),
        _offer(_fork, '1.3.0'),
      ]);
      expect(picked!.repo, _fork);
    });
  });

  group('telling whose update it is', () {
    test('another repository\'s is foreign, the origin\'s is not', () {
      expect(
        isForeignUpdate(_installed(repo: _origin, updateRepo: _fork)),
        isTrue,
      );
      expect(
        isForeignUpdate(_installed(repo: _origin, updateRepo: _origin)),
        isFalse,
      );
      expect(isForeignUpdate(_installed(updateRepo: _fork)), isFalse);
      expect(isForeignUpdate(_installed(repo: _origin)), isFalse);
    });

    test('a repository is the same however its address is spelled', () {
      expect(
        isSameRepo(
          Repo(jsonUrl: 'https://Origin.test/index.json/ '),
          Repo(jsonUrl: 'https://origin.test/index.json'),
        ),
        isTrue,
      );
      expect(isSameRepo(_origin, _fork), isFalse);
      expect(isSameRepo(Repo(), Repo()), isFalse);
      // A name proves nothing: anyone can take one.
      expect(
        isSameRepo(
          Repo(name: 'Same', jsonUrl: 'https://a.test/index.json'),
          Repo(name: 'Same', jsonUrl: 'https://b.test/index.json'),
        ),
        isFalse,
      );
    });

    test('two repositories with one name read by their addresses', () {
      final twin = Repo(name: 'Origin', jsonUrl: 'https://twin.test/index.json');
      expect(repoLabel(_origin, _fork), 'Origin');
      expect(repoLabel(_origin, twin), 'origin.test');
      expect(repoLabel(twin, _origin), 'twin.test');
    });
  });

  group('where an update is installed from', () {
    final repos = [_other, _origin, _fork];

    test('the repository the update was found in, alone', () {
      expect(
        reposForUpdate(
          repos,
          _installed(repo: _origin, updateRepo: _fork),
          anyVersion: false,
        ),
        [_fork],
      );
    });

    test('the origin when no update repository is known', () {
      expect(
        reposForUpdate(repos, _installed(repo: _origin), anyVersion: false),
        [_origin],
      );
    });

    test('a removed update repository falls back on the origin', () {
      expect(
        reposForUpdate(
          [_other, _origin],
          _installed(repo: _origin, updateRepo: _fork),
          anyVersion: false,
        ),
        [_origin],
      );
    });

    test('a reinstall asks the origin first, then the others', () {
      expect(
        reposForUpdate(repos, _installed(repo: _origin), anyVersion: true),
        [_origin, _other, _fork],
      );
    });

    test('with nothing known, every repository', () {
      expect(reposForUpdate(repos, _installed(), anyVersion: false), repos);
    });
  });

  test('versions compare by number, not by text', () {
    expect(compareVersions('1.2.0', '1.10.0'), lessThan(0));
  });

  group('recording updates', () {
    late Directory directory;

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
      directory = await Directory.systemTemp.createTemp('extension-update-');
      app.isar = await Isar.open(
        [SourceSchema, SettingsSchema],
        directory: directory.path,
        name: 'extension_update_${directory.path.hashCode}',
      );
    });

    tearDown(() async {
      await app.isar.close(deleteFromDisk: true);
      if (await directory.exists()) {
        await directory.delete(recursive: true);
      }
    });

    Source stored() => app.isar.sources.getSync(1)!;

    Future<void> apply(
      List<ExtensionOffer> offers, {
      bool autoUpdate = false,
      Set<String>? read,
    }) => applyExtensionUpdates(
      offers: {1: offers},
      readRepos:
          read ??
          {
            for (final r in [_origin, _fork, _other]) r.jsonUrl!,
          },
      autoUpdate: autoUpdate,
      androidProxyServer: '',
      itemType: ItemType.manga,
    );

    test('a fork\'s update is kept with where it comes from', () async {
      await app.isar.writeTxn(
        () async => app.isar.sources.put(_installed(repo: _origin)),
      );
      await apply([_offer(_origin, '1.0.0'), _offer(_fork, '1.1.0')]);
      expect(stored().versionLast, '1.1.0');
      expect(stored().updateRepo, _fork);
      expect(stored().version, '1.0.0');
    });

    test('the origin catching up takes the update back over', () async {
      await app.isar.writeTxn(
        () async => app.isar.sources.put(
          _installed(repo: _origin, updateRepo: _fork, versionLast: '1.1.0'),
        ),
      );
      await apply([_offer(_origin, '1.2.0'), _offer(_fork, '1.1.0')]);
      expect(stored().versionLast, '1.2.0');
      expect(stored().updateRepo, _origin);
    });

    test('an update that is gone is taken back', () async {
      await app.isar.writeTxn(
        () async => app.isar.sources.put(
          _installed(repo: _origin, updateRepo: _fork, versionLast: '1.1.0'),
        ),
      );
      await apply([_offer(_origin, '1.0.0')]);
      expect(stored().versionLast, '1.0.0');
      expect(stored().updateRepo, isNull);
    });

    test('but not when its repository could not be read', () async {
      await app.isar.writeTxn(
        () async => app.isar.sources.put(
          _installed(repo: _origin, updateRepo: _fork, versionLast: '1.1.0'),
        ),
      );
      await apply([_offer(_origin, '1.0.0')], read: {_origin.jsonUrl!});
      expect(stored().versionLast, '1.1.0');
      expect(stored().updateRepo, _fork);
    });

    test('a foreign update is never installed on its own', () async {
      await app.isar.writeTxn(
        () async => app.isar.sources.put(_installed(repo: _origin)),
      );
      await apply([_offer(_fork, '2.0.0')], autoUpdate: true);
      expect(stored().version, '1.0.0');
      expect(stored().versionLast, '2.0.0');
      expect(stored().updateRepo, _fork);
    });
  });
}
