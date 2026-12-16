import 'package:material_ui/material_ui.dart';
import 'package:shiori/shiori.dart';
import 'package:mangayomi_core/utils/language.dart';

/// Turns a language's extensions on or off.
class ExtensionLangListTileWidget extends StatelessWidget {
  final String lang;
  final String? label;
  final bool value;
  final Function(bool) onChanged;
  const ExtensionLangListTileWidget({
    super.key,
    required this.lang,
    this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return ShioriSwitchRow(
      title: label ?? languageName(context, lang.toLowerCase()),
      value: value,
      onChanged: onChanged,
    );
  }
}
