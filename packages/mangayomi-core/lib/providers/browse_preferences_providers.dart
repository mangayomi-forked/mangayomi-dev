import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi_core/repositories/settings_repository.dart';

final hideLibraryEntriesInBrowseStateProvider =
    NotifierProvider<HideLibraryEntriesInBrowseState, bool>(
      HideLibraryEntriesInBrowseState.new,
    );

class HideLibraryEntriesInBrowseState extends Notifier<bool> {
  @override
  bool build() {
    return settingsRepository.currentOrNull?.hideLibraryEntriesInBrowse ??
        false;
  }

  void set(bool value) {
    state = value;
    settingsRepository.update((s) => s.hideLibraryEntriesInBrowse = value);
  }
}

/// The content warning levels extensions may load: "safe", "mixed", "nsfw".
/// Null follows the NSFW visibility switch.
final extensionAllowedContentWarningsStateProvider =
    NotifierProvider<ExtensionAllowedContentWarningsState, List<String>?>(
      ExtensionAllowedContentWarningsState.new,
    );

class ExtensionAllowedContentWarningsState extends Notifier<List<String>?> {
  @override
  List<String>? build() {
    return settingsRepository.currentOrNull?.extensionAllowedContentWarnings;
  }

  void set(List<String>? value) {
    state = value;
    settingsRepository.update((s) => s.extensionAllowedContentWarnings = value);
  }
}

final applyExtensionContentWarningsToInstalledStateProvider =
    NotifierProvider<ApplyExtensionContentWarningsToInstalledState, bool>(
      ApplyExtensionContentWarningsToInstalledState.new,
    );

class ApplyExtensionContentWarningsToInstalledState extends Notifier<bool> {
  @override
  bool build() {
    return settingsRepository
            .currentOrNull
            ?.applyExtensionContentWarningsToInstalled ??
        false;
  }

  void set(bool value) {
    state = value;
    settingsRepository.update(
      (s) => s.applyExtensionContentWarningsToInstalled = value,
    );
  }
}

final showImagesInDescriptionsStateProvider =
    NotifierProvider<ShowImagesInDescriptionsState, bool>(
      ShowImagesInDescriptionsState.new,
    );

class ShowImagesInDescriptionsState extends Notifier<bool> {
  @override
  bool build() {
    return settingsRepository.currentOrNull?.showImagesInDescriptions ?? false;
  }

  void set(bool value) {
    state = value;
    settingsRepository.update((s) => s.showImagesInDescriptions = value);
  }
}
