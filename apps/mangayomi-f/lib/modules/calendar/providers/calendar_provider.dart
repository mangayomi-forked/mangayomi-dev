import 'package:mangayomi_core/models/manga.dart';
import 'package:mangayomi_core/repositories/manga_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
part 'calendar_provider.g.dart';

@riverpod
Stream<List<Manga>> getCalendarStream(Ref ref, {ItemType? itemType}) async* {
  if (itemType == null) {
    yield const [];
    return;
  }
  yield* mangaRepository.watchCalendarFavorites(itemType);
}
