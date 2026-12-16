import 'package:material_ui/material_ui.dart';
import 'package:mangayomi_core/utils/language.dart';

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
    return ListTile(
      onTap: () {
        onChanged(!value);
      },
      title: Text(label ?? completeLanguageName(lang.toLowerCase())),
      trailing: Switch(
        value: value,
        onChanged: (value) {
          onChanged(value);
        },
      ),
    );
  }
}
