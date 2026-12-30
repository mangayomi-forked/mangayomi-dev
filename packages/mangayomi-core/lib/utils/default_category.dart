import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi_core/models/manga.dart';
import 'package:mangayomi_core/providers/default_category_providers.dart';
import 'package:mangayomi_core/repositories/category_repository.dart';

/// The category id configured as the default for [itemType], or null when the
/// user chose "Always ask". The stored id is not validated here.
int? readDefaultCategoryId(WidgetRef ref, ItemType itemType) {
  return switch (itemType) {
    ItemType.manga => ref.read(defaultCategoryMangaIdStateProvider),
    ItemType.anime => ref.read(defaultCategoryAnimeIdStateProvider),
    ItemType.novel => ref.read(defaultCategoryNovelIdStateProvider),
  };
}

/// Reactive version of [readDefaultCategoryId] for screens that display it.
int? watchDefaultCategoryId(WidgetRef ref, ItemType itemType) {
  return switch (itemType) {
    ItemType.manga => ref.watch(defaultCategoryMangaIdStateProvider),
    ItemType.anime => ref.watch(defaultCategoryAnimeIdStateProvider),
    ItemType.novel => ref.watch(defaultCategoryNovelIdStateProvider),
  };
}

/// Stores the default category for [itemType]; null means "Always ask".
void setDefaultCategoryId(WidgetRef ref, ItemType itemType, int? value) {
  switch (itemType) {
    case ItemType.manga:
      ref.read(defaultCategoryMangaIdStateProvider.notifier).set(value);
    case ItemType.anime:
      ref.read(defaultCategoryAnimeIdStateProvider.notifier).set(value);
    case ItemType.novel:
      ref.read(defaultCategoryNovelIdStateProvider.notifier).set(value);
  }
}

/// The configured default category id for [itemType] when that category still
/// exists and belongs to the same item type; otherwise null, so callers fall
/// back to asking (or to their existing behavior). A deleted category or one
/// from another item type leaves the stale id ignored.
int? resolveDefaultCategoryId(WidgetRef ref, ItemType itemType) {
  final configured = readDefaultCategoryId(ref, itemType);
  if (configured == null) return null;
  final category = categoryRepository.findById(configured);
  if (category == null || category.forItemType != itemType) return null;
  return configured;
}
