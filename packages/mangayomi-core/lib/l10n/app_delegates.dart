import 'package:material_ui/material_ui.dart';
import 'package:mangayomi_core/l10n/generated/app_localizations.dart';

/// The delegates a MaterialApp needs for this app's strings plus the framework
/// ones.
///
/// The generated list names the deprecated flutter_localizations delegates,
/// whose resource types the material_ui MaterialApp cannot resolve, and the
/// build regenerates that file. So the list is built here, from packages the
/// app actually resolves.
const List<LocalizationsDelegate<dynamic>> appLocalizationsDelegates =
    <LocalizationsDelegate<dynamic>>[
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ];
