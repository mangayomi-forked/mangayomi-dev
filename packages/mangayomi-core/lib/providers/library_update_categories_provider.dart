import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi_core/repositories/settings_repository.dart';

/// The categories a whole-library update is limited to; empty means every
/// category.
final libraryUpdateCategoriesProvider =
    NotifierProvider<LibraryUpdateCategoriesNotifier, List<int>>(
      LibraryUpdateCategoriesNotifier.new,
    );

class LibraryUpdateCategoriesNotifier extends Notifier<List<int>> {
  @override
  List<int> build() =>
      settingsRepository.current.libraryUpdateCategories ?? const [];

  void set(List<int> value) {
    state = value;
    settingsRepository.update((s) => s.libraryUpdateCategories = value);
  }
}
