import 'package:mangayomi_core/eval/model/m_manga.dart';
import 'package:mangayomi_core/models/source.dart';
import 'package:mangayomi_core/repositories/manga_repository.dart';

String _normalizeKey(String? value) => (value ?? '').trim().toLowerCase();

/// A snapshot of the library entries belonging to one source/item type,
/// keyed by title and link.
///
/// Taken once per fetched page so adding an entry to the library later in the
/// session does not make an already-shown result vanish.
class BrowseLibrarySnapshot {
  const BrowseLibrarySnapshot({this.names = const {}, this.links = const {}});

  static const empty = BrowseLibrarySnapshot();

  final Set<String> names;
  final Set<String> links;

  bool get isEmpty => names.isEmpty && links.isEmpty;

  bool contains(MManga manga) {
    if (isEmpty) return false;
    final name = _normalizeKey(manga.name);
    if (name.isNotEmpty && names.contains(name)) return true;
    final link = _normalizeKey(manga.link);
    if (link.isNotEmpty && links.contains(link)) return true;
    return false;
  }
}

/// Reads the current library entries for the source's item type and source.
BrowseLibrarySnapshot snapshotBrowseLibrary(Source source) {
  final favoriteIds = <int>{};
  final sources = mangaRepository.getFavoritesByItemType(source.itemType);
  final names = <String>{};
  final links = <String>{};
  for (final manga in sources) {
    if (!(manga.favorite ?? false)) continue;
    if (manga.itemType != source.itemType) continue;
    final bool sameSource;
    if (manga.sourceId != null && source.id != null) {
      sameSource = manga.sourceId == source.id;
    } else {
      sameSource =
          manga.source == source.name &&
          (source.lang == null ||
              source.lang!.isEmpty ||
              manga.lang == source.lang);
    }
    if (!sameSource) continue;
    final id = manga.id;
    if (id != null && !favoriteIds.add(id)) continue;
    final name = _normalizeKey(manga.name);
    if (name.isNotEmpty) names.add(name);
    final link = _normalizeKey(manga.link);
    if (link.isNotEmpty) links.add(link);
  }
  return BrowseLibrarySnapshot(
    names: Set.unmodifiable(names),
    links: Set.unmodifiable(links),
  );
}

/// Filters display results only; records in the database are untouched.
List<MManga> filterBrowseEntriesByLibrary(
  Iterable<MManga> entries,
  BrowseLibrarySnapshot snapshot,
) {
  if (snapshot.isEmpty) return entries.toList();
  return entries.where((entry) => !snapshot.contains(entry)).toList();
}
