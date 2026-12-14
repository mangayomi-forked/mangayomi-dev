import 'package:mangayomi_core/models/category.dart';
import 'package:mangayomi_core/models/manga.dart';
import 'package:mangayomi_core/repositories/category_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
part 'isar_providers.g.dart';

@riverpod
Stream<List<Category>> getMangaCategorieStream(
  Ref ref, {
  required ItemType itemType,
}) async* {
  yield* categoryRepository.watchByItemTypeSimple(itemType);
}
