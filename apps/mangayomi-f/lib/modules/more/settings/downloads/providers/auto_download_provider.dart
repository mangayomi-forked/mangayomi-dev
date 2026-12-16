import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi_core/repositories/settings_repository.dart';

/// Whether a library update queues the new chapters it finds. Hand-written
/// rather than generated: the provider generator is not run on this branch.
class DownloadNewChaptersNotifier extends Notifier<bool> {
  @override
  bool build() => settingsRepository.current.downloadNewChapters ?? false;

  void set(bool value) {
    state = value;
    settingsRepository.update((s) => s.downloadNewChapters = value);
  }
}

final downloadNewChaptersProvider =
    NotifierProvider<DownloadNewChaptersNotifier, bool>(
      DownloadNewChaptersNotifier.new,
    );

/// The categories a library update downloads new chapters in; empty means
/// every category.
class DownloadNewChaptersCategoriesNotifier extends Notifier<List<int>> {
  @override
  List<int> build() =>
      settingsRepository.current.downloadNewChaptersCategories ?? const [];

  void set(List<int> value) {
    state = value;
    settingsRepository.update((s) => s.downloadNewChaptersCategories = value);
  }
}

final downloadNewChaptersCategoriesProvider =
    NotifierProvider<DownloadNewChaptersCategoriesNotifier, List<int>>(
      DownloadNewChaptersCategoriesNotifier.new,
    );

/// The categories a library update never downloads new chapters in; one of
/// these wins over an included category.
class DownloadNewChaptersExcludedCategoriesNotifier
    extends Notifier<List<int>> {
  @override
  List<int> build() =>
      settingsRepository.current.downloadNewChaptersExcludedCategories ??
      const [];

  void set(List<int> value) {
    state = value;
    settingsRepository.update(
      (s) => s.downloadNewChaptersExcludedCategories = value,
    );
  }
}

final downloadNewChaptersExcludedCategoriesProvider =
    NotifierProvider<
      DownloadNewChaptersExcludedCategoriesNotifier,
      List<int>
    >(DownloadNewChaptersExcludedCategoriesNotifier.new);
