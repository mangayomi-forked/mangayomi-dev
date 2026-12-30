import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi_core/repositories/settings_repository.dart';

/// The category new manga entries are added to; null always asks.
final defaultCategoryMangaIdStateProvider =
    NotifierProvider<DefaultCategoryMangaIdState, int?>(
      DefaultCategoryMangaIdState.new,
    );

class DefaultCategoryMangaIdState extends Notifier<int?> {
  @override
  int? build() {
    return settingsRepository.currentOrNull?.defaultCategoryMangaId;
  }

  void set(int? value) {
    state = value;
    settingsRepository.update((s) => s.defaultCategoryMangaId = value);
  }
}

/// The category new anime entries are added to; null always asks.
final defaultCategoryAnimeIdStateProvider =
    NotifierProvider<DefaultCategoryAnimeIdState, int?>(
      DefaultCategoryAnimeIdState.new,
    );

class DefaultCategoryAnimeIdState extends Notifier<int?> {
  @override
  int? build() {
    return settingsRepository.currentOrNull?.defaultCategoryAnimeId;
  }

  void set(int? value) {
    state = value;
    settingsRepository.update((s) => s.defaultCategoryAnimeId = value);
  }
}

/// The category new novel entries are added to; null always asks.
final defaultCategoryNovelIdStateProvider =
    NotifierProvider<DefaultCategoryNovelIdState, int?>(
      DefaultCategoryNovelIdState.new,
    );

class DefaultCategoryNovelIdState extends Notifier<int?> {
  @override
  int? build() {
    return settingsRepository.currentOrNull?.defaultCategoryNovelId;
  }

  void set(int? value) {
    state = value;
    settingsRepository.update((s) => s.defaultCategoryNovelId = value);
  }
}
