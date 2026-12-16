import 'package:material_ui/material_ui.dart';
import 'package:mangayomi_core/models/chapter.dart';
import 'package:mangayomi/modules/manga/reader/mixins/chapter_controller_mixin.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi_core/repositories/settings_repository.dart';
import 'package:mangayomi_core/utils/chapter_gaps.dart';

/// Before [reader] goes on to [next]: when that skips chapter numbers no
/// chapter of the series carries, says which, and whether to go on anyway.
///
/// Next chapter used to jump over the gap without a word, which in
/// fullscreen left the reader a chapter further on than they thought. True
/// to go on: right away when nothing is skipped, or when the warning was
/// turned off in the reader's settings.
Future<bool> confirmSkippingMissingChapters(
  BuildContext context,
  ChapterControllerMixin reader,
  Chapter next,
) async {
  final settings = settingsRepository.current;
  if (!(settings.warnMissingChapters ?? true)) return true;
  final manga = reader.getManga();
  final missing = missingNumbersBetween(
    manga.name ?? '',
    reader.chapter,
    next,
    manga.chapters,
  );
  if (missing.isEmpty) return true;
  final count = missing.numberCount;
  final nextName = next.name ?? 'Chapter ${next.id}';
  final goOn = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(count == 1 ? '1 chapter missing' : '$count chapters missing'),
      content: Text(
        '${formatChapterNumberRanges(missing)}\n\n'
        'Going on skips ${count == 1 ? 'it' : 'them'}, to $nextName.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(context.l10n.cancel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text('Continue'),
        ),
      ],
    ),
  );
  return goOn ?? false;
}
