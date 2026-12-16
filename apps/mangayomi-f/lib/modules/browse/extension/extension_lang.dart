import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi_core/models/manga.dart';
import 'package:mangayomi_core/models/source.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi_core/repositories/source_repository.dart';
import 'package:mangayomi/modules/browse/extension/widgets/extension_lang_list_tile_widget.dart';
import 'package:mangayomi_core/utils/global_style.dart';
import 'package:mangayomi_core/utils/language.dart';
import 'package:super_sliver_list/super_sliver_list.dart';
import 'package:mangayomi_core/utils/platform_utils.dart';

class ExtensionsLang extends ConsumerWidget {
  final ItemType itemType;
  const ExtensionsLang({required this.itemType, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = l10nLocalizations(context)!;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.extensions),
        actions: [
          PopupMenuButton(
            popUpAnimationStyle: popupAnimationStyle,
            itemBuilder: (context) {
              return [
                PopupMenuItem<int>(value: 0, child: Text(l10n.enable_all)),
                PopupMenuItem<int>(value: 1, child: Text(l10n.disable_all)),
              ];
            },
            onSelected: (value) {
              bool enable = true;
              if (value == 0) {
              } else if (value == 1) {
                enable = false;
              }
              final sources = sourceRepository.getByItemType(itemType);
              final now = DateTime.now().millisecondsSinceEpoch;
              for (var source in sources) {
                source
                  ..isActive = enable
                  ..updatedAt = now;
              }
              sourceRepository.putAll(sources);
            },
          ),
        ],
      ),
      body: StreamBuilder(
        stream: sourceRepository.watchByItemType(itemType),
        builder: (context, snapshot) {
          List<Source>? entries = snapshot.hasData ? snapshot.data : [];
          // Group by the name the user sees, so two codes with the same name
          // (es-419 and es-la, or "All" and "all") are one row that switches
          // every source behind that name.
          final groups = <String, List<Source>>{};
          for (final source in entries!) {
            final label = completeLanguageName(source.lang ?? '').trim();
            groups.putIfAbsent(label, () => []).add(source);
          }
          final labels = groups.keys.toList()..sort();

          return SuperListView.builder(
            padding: pageInsets(context),
            itemCount: labels.length,
            itemBuilder: (context, index) {
              final label = labels[index];
              final group = groups[label]!;
              return ExtensionLangListTileWidget(
                lang: group.first.lang ?? '',
                label: label,
                onChanged: (val) {
                  final now = DateTime.now().millisecondsSinceEpoch;
                  final toUpdate = group
                      .map((source) => source..isActive = val..updatedAt = now)
                      .toList();
                  sourceRepository.putAll(toUpdate);
                },
                value: group.any((source) => source.isActive ?? false),
              );
            },
          );
        },
      ),
    );
  }
}
