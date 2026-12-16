import 'package:mangayomi_core/models/manga.dart';
import 'package:mangayomi_core/models/track_search.dart';

class TrackLibrarySection {
  String name;
  Future<List<TrackSearch>?> Function() func;
  ItemType itemType;
  int syncId;
  bool isSearch;

  /// Whether what [func] answered is kept and shown again next time. Off for
  /// what is read from the device, which is current already.
  bool cache;

  TrackLibrarySection({
    required this.name,
    required this.func,
    required this.syncId,
    this.itemType = ItemType.manga,
    this.isSearch = false,
    this.cache = true,
  });
}
