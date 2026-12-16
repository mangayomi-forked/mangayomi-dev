import 'package:material_ui/material_ui.dart';
import 'package:mangayomi_core/models/source.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi_core/services/extension_update.dart';

/// What to do with the updates that come from another repository when
/// updating everything.
enum ForeignUpdatesChoice { includeThem, skipThem }

/// Asks once, for all of [foreign] together, whether "Update all" takes the
/// updates another repository offers. Each extension then follows that
/// repository, so the same one is not asked about again.
///
/// Null when dismissed: nothing is updated. [hasOthers] says whether anything
/// is left to update without them; if not, skipping them is no choice.
Future<ForeignUpdatesChoice?> showForeignUpdatesDialog(
  BuildContext context, {
  required List<Source> foreign,
  required bool hasOthers,
}) {
  final l10n = l10nLocalizations(context)!;
  return showDialog<ForeignUpdatesChoice>(
    context: context,
    builder: (dialogContext) {
      final caption = Theme.of(dialogContext).textTheme.bodySmall
          ?.copyWith(fontSize: 12);
      return AlertDialog(
        title: Text(l10n.update_all_foreign),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.update_all_foreign_msg),
              const SizedBox(height: 12),
              for (final source in foreign)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(source.name ?? ''),
                      Text(
                        '${repoLabel(source.repo, source.updateRepo)} -> '
                        '${repoLabel(source.updateRepo, source.repo)}',
                        style: caption,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              MaterialLocalizations.of(dialogContext).cancelButtonLabel,
            ),
          ),
          if (hasOthers)
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, ForeignUpdatesChoice.skipThem),
              child: Text(l10n.update_all_skip_foreign),
            ),
          ElevatedButton(
            onPressed: () =>
                Navigator.pop(dialogContext, ForeignUpdatesChoice.includeThem),
            child: Text(l10n.update_all),
          ),
        ],
      );
    },
  );
}
