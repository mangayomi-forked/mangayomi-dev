import 'dart:async';

import 'package:isar_community/isar.dart';
import 'package:mangayomi_core/database/isar.dart';
import 'package:mangayomi_core/eval/model/source_preference.dart';
import 'package:mangayomi_core/models/changed.dart';
import 'package:mangayomi_core/models/manga.dart';
import 'package:mangayomi_core/models/settings.dart';
import 'package:mangayomi_core/models/source.dart';
import 'package:mangayomi_core/repositories/changed_part_repository.dart';
import 'package:mangayomi_core/repositories/db_write_queue.dart';
import 'package:mangayomi_core/utils/log/logger.dart';

class SourceRepository {
  Source? getById(int id) => isar.sources.getSync(id);

  List<Source> getAll() => isar.sources.filter().idIsNotNull().findAllSync();

  /// How many rows the last read of an item type's source list had to skip
  /// because this build cannot decode them.
  ///
  /// A database moved in from another Mangayomi version records its extensions
  /// in a layout this build does not share, and then *every* row lands here.
  /// The list is simply empty without this said somewhere, so the extensions
  /// screen reads this back and offers the way out.
  final unreadable = <ItemType, int>{};

  int unreadableFor(ItemType itemType) => unreadable[itemType] ?? 0;

  /// Reads the rows [ids] name, dropping the ones this build cannot decode.
  ///
  /// Isar decodes a whole result set at once, so a single row written under a
  /// different property layout (another build of the app sharing this database,
  /// a restore, a damaged row) made every read of the collection throw: the
  /// extensions list stayed empty for good and every repository fetch died
  /// before it recorded anything, with nothing on screen to say why. Such a row
  /// is unusable here anyway, so read row by row and keep the ones that decode.
  /// A dropped row is left in place: the repository it came from rewrites it.
  List<Source> _readable(Iterable<int> ids, {ItemType? itemType}) {
    final sources = <Source>[];
    var skipped = 0;
    for (final id in ids) {
      try {
        final source = isar.sources.getSync(id);
        if (source != null) sources.add(source);
      } catch (e) {
        skipped++;
        AppLogger.log(
          'source $id could not be read and was skipped: $e',
          logLevel: LogLevel.error,
        );
      }
    }
    if (itemType != null) unreadable[itemType] = skipped;
    return sources;
  }

  /// The row [id] names, or null when there is none or it cannot be decoded.
  ///
  /// Null means "nothing here" to the caller, which lets a repository listing
  /// take the place of a row this build cannot read instead of aborting the
  /// whole fetch.
  Future<Source?> findByIdAsync(int id) async {
    try {
      return await isar.sources.get(id);
    } catch (e) {
      AppLogger.log(
        'source $id could not be read: $e',
        logLevel: LogLevel.error,
      );
      return null;
    }
  }

  List<Source> getAllOrInstalled({bool installedOnly = false}) {
    var sourcesFilter = isar.sources.filter().idIsNotNull();
    if (installedOnly) {
      sourcesFilter = sourcesFilter.isActiveEqualTo(true).isAddedEqualTo(true);
    }
    return sourcesFilter.findAllSync();
  }

  Future<List<Source>> getNonLocalByItemType(ItemType itemType) async {
    final ids = await isar.sources
        .filter()
        .idIsNotNull()
        .itemTypeEqualTo(itemType)
        .and()
        .isLocalEqualTo(false)
        .idProperty()
        .findAll();
    return _readable(ids, itemType: itemType);
  }

  Source? findByNameAndLang(String? name, String? lang) =>
      isar.sources.filter().nameEqualTo(name).langEqualTo(lang).findFirstSync();

  List<Source> getInstalledByItemType(ItemType itemType) => isar.sources
      .filter()
      .isAddedEqualTo(true)
      .itemTypeEqualTo(itemType)
      .findAllSync();

  // Use composite index (itemType, isAdded) via where() for an index scan,
  // then narrow to isActive=true with a secondary filter on the small result set.
  Stream<List<Source>> watchAddedAndActiveByItemType(ItemType itemType) => isar
      .sources
      .where()
      .itemTypeIsAddedEqualTo(itemType, true)
      .filter()
      .isActiveEqualTo(true)
      .watch(fireImmediately: true);

  Stream<List<Source>> watchWithCodeByItemType(ItemType itemType) => isar
      .sources
      .filter()
      .sourceCodeIsNotEmpty()
      .and()
      .itemTypeEqualTo(itemType)
      .watch(fireImmediately: true);

  bool isNotEmptyActiveByItemTypeLangName(
    ItemType itemType,
    String lang,
    String name,
  ) => isar.sources
      .where()
      .itemTypeIsAddedEqualTo(itemType, true)
      .filter()
      .langContains(lang, caseSensitive: false)
      .and()
      .nameContains(name, caseSensitive: false)
      .and()
      .isActiveEqualTo(true)
      .isNotEmptySync();

  List<Source> getActiveByItemTypeLangName(
    ItemType itemType,
    String lang,
    String name,
  ) => isar.sources
      .where()
      .itemTypeIsAddedEqualTo(itemType, true)
      .filter()
      .langContains(lang, caseSensitive: false)
      .and()
      .nameContains(name, caseSensitive: false)
      .and()
      .isActiveEqualTo(true)
      .findAllSync();

  Stream<List<Source>> watchActiveByItemTypeLangName(
    ItemType itemType,
    String lang,
    String name,
  ) => isar.sources
      .where()
      .itemTypeIsAddedEqualTo(itemType, true)
      .filter()
      .langContains(lang, caseSensitive: false)
      .and()
      .nameContains(name, caseSensitive: false)
      .and()
      .isActiveEqualTo(true)
      .watch(fireImmediately: true);

  Stream<List<Source>> watchActiveExcludingHiddenItemTypes({
    required bool hideManga,
    required bool hideAnime,
    required bool hideNovel,
  }) => isar.sources
      .where()
      .isActiveEqualTo(true)
      .filter()
      .optional(hideManga, (q) => q.not().itemTypeEqualTo(ItemType.manga))
      .optional(hideAnime, (q) => q.not().itemTypeEqualTo(ItemType.anime))
      .optional(hideNovel, (q) => q.not().itemTypeEqualTo(ItemType.novel))
      .watch(fireImmediately: true);

  List<Source> getPinnedByItemType(ItemType itemType) => isar.sources
      .filter()
      .isPinnedEqualTo(true)
      .and()
      .itemTypeEqualTo(itemType)
      .findAllSync();

  List<Source> getAddedByItemType(ItemType itemType) => _readable(
    isar.sources
        .where()
        .itemTypeIsAddedEqualTo(itemType, true)
        .filter()
        .idIsNotNull()
        .idProperty()
        .findAllSync(),
    itemType: itemType,
  );

  List<Id> getOrphanedLocalIds() => isar.sources
      .filter()
      .idIsNotNull()
      .isLocalEqualTo(true)
      .isAddedEqualTo(false)
      .idProperty()
      .findAllSync();

  List<Source> getByItemType(ItemType itemType) => _readable(
    isar.sources
        .filter()
        .idIsNotNull()
        .itemTypeEqualTo(itemType)
        .idProperty()
        .findAllSync(),
    itemType: itemType,
  );

  Stream<List<Source>> watchByItemType(ItemType itemType) => isar.sources
      .filter()
      .itemTypeEqualTo(itemType)
      .watch(fireImmediately: true);

  Stream<List<Source>> watchActiveByItemType(ItemType itemType) => isar.sources
      .where()
      .isActiveEqualTo(true)
      .filter()
      .itemTypeEqualTo(itemType)
      .watch(fireImmediately: true);

  // where().isActiveEqualTo() uses the isActive index for an efficient primary
  // scan; itemType and repo-visibility are secondary filters on the smaller set.
  // The ids are read first and the rows one by one, so a row this build cannot
  // decode costs its own listing instead of the whole extensions screen.
  Stream<List<Source>> watchActiveVisibleByItemType(ItemType itemType) => isar
      .sources
      .where()
      .isActiveEqualTo(true)
      .filter()
      .itemTypeEqualTo(itemType)
      .group(
        (q) => q.repoIsNull().or().repo(
          (q) => q.hiddenIsNull().or().hiddenEqualTo(false),
        ),
      )
      .idProperty()
      .watch(fireImmediately: true)
      .map((ids) => _readable(ids, itemType: itemType));

  // Stamps updatedAt for callers that just want to persist a mutated Source
  // they already hold, without setting the timestamp themselves.
  Future<void> save(Source source) => dbWriteQueue.run(() {
    isar.writeTxnSync(() {
      source.updatedAt = DateTime.now().millisecondsSinceEpoch;
      isar.sources.putSync(source);
    });
  });

  Future<void> delete(int id) =>
      dbWriteQueue.run(() => isar.writeTxn(() => isar.sources.delete(id)));

  Future<void> clearAll() =>
      dbWriteQueue.run(() => isar.writeTxnSync(() => isar.sources.clearSync()));

  // Sync primitive below is for callers already inside a write transaction
  // opened by another repository's transaction()/writeTransaction() (e.g.
  // restoreRepository) — it doesn't queue on its own.
  void putAllSync(List<Source> sources) => isar.sources.putAllSync(sources);

  void clearSync() => isar.sources.clearSync();

  // Marks source as the last one tapped into within itemType, so it sorts
  // first next time; every other source of that itemType loses the flag.
  Future<void> markLastUsed(ItemType itemType, int? sourceId) =>
      dbWriteQueue.run(
        () => isar.writeTxn(() async {
          final sources = await isar.sources
              .filter()
              .idIsNotNull()
              .itemTypeEqualTo(itemType)
              .findAll();
          final updated = sources.map((src) {
            return src
              ..lastUsed = src.id == sourceId
              ..updatedAt = DateTime.now().millisecondsSinceEpoch;
          }).toList();
          await isar.sources.putAll(updated);
        }),
      );

  Future<void> putAll(List<Source> sources) => dbWriteQueue.run(
    () => isar.writeTxnSync(() => isar.sources.putAllSync(sources)),
  );

  Future<void> deleteAll(List<int> ids) =>
      dbWriteQueue.run(() => isar.writeTxn(() => isar.sources.deleteAll(ids)));

  // Obsolete/local sources have nothing to reinstall from, so they're fully
  // deleted; everything else just gets its code/flags cleared so it drops
  // back to "not installed" without losing its browse-list entry. Either way
  // its preferences (both value tables) are wiped, since they're meaningless
  // once the source is gone or has no code to read them.
  Future<void> uninstall(Object refOrSource, [Source? source]) =>
      dbWriteQueue.run(() {
        final target = source ?? refOrSource as Source;
        final sourcePrefsIds = isar.sourcePreferences
            .filter()
            .sourceIdEqualTo(target.id!)
            .idProperty()
            .findAllSync();
        final sourcePrefsStringIds = isar.sourcePreferenceStringValues
            .filter()
            .sourceIdEqualTo(target.id!)
            .idProperty()
            .findAllSync();
        isar.writeTxnSync(() {
          if ((target.isObsolete ?? false) || (target.isLocal ?? false)) {
            isar.sources.deleteSync(target.id!);
            changedPartRepository.recordIfSyncOn(
              ActionType.removeExtension,
              target.id,
              "{}",
              false,
            );
          } else {
            isar.sources.putSync(
              target
                ..sourceCode = ""
                ..isAdded = false
                ..isPinned = false
                ..versionLast = target.version
                ..updatedAt = DateTime.now().millisecondsSinceEpoch,
            );
          }
          isar.sourcePreferences.deleteAllSync(sourcePrefsIds);
          isar.sourcePreferenceStringValues.deleteAllSync(sourcePrefsStringIds);
        });
      });

  // Escape hatch for source-rooted transactions too specific to name.
  Future<T> transaction<T>(FutureOr<T> Function() body) =>
      dbWriteQueue.run(body);
}

final sourceRepository = SourceRepository();
