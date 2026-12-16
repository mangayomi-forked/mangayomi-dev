import 'package:material_ui/material_ui.dart';
import 'package:mangayomi_core/models/settings.dart';
import 'package:mangayomi_core/repositories/settings_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:mangayomi_core/l10n/generated/app_localizations.dart';
part 'l10n_providers.g.dart';

@riverpod
class L10nLocaleState extends _$L10nLocaleState {
  @override
  Locale build() {
    final locale = _getLocale();
    return Locale(locale.languageCode ?? "en", locale.countryCode ?? "");
  }

  L10nLocale _getLocale() {
    // A widget mounted before the database (a test, or a first frame on a
    // damaged install) has no settings row to read; English is the fallback.
    return settingsRepository.currentOrNull?.locale ??
        L10nLocale(languageCode: "en", countryCode: "");
  }

  /// On a new install, whose language was never chosen, takes the device's
  /// language when the app speaks it. A new install otherwise opened in
  /// English whatever the device was set to.
  void adoptDeviceLocaleIfUnset() {
    if (settingsRepository.currentOrNull?.locale != null) return;
    final device = WidgetsBinding.instance.platformDispatcher.locale;
    Locale? match;
    for (final locale in AppLocalizations.supportedLocales) {
      if (locale.languageCode != device.languageCode) continue;
      // The same region wins; another one of that language is kept for later
      // in the walk, so it is only used when no exact match turns up.
      if (locale.countryCode == device.countryCode) {
        match = locale;
        break;
      }
      match ??= locale;
    }
    if (match != null) setLocale(match);
  }

  void setLocale(Locale locale) async {
    settingsRepository.update(
      (s) => s.locale = L10nLocale(
        languageCode: locale.languageCode,
        countryCode: locale.countryCode,
      ),
    );
    state = locale;
  }
}

AppLocalizations? l10nLocalizations(BuildContext context) =>
    AppLocalizations.of(context);
Locale currentLocale(BuildContext context) {
  return Localizations.localeOf(context);
}

extension L10nExtension on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this)!;
}
