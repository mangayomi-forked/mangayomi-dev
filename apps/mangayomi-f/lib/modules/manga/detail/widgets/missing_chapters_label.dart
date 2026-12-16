import 'package:material_ui/material_ui.dart';
import 'package:mangayomi_core/models/manga.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi_core/utils/chapter_gaps.dart';
import 'package:mangayomi_core/utils/extensions/manga_extensions.dart';

/// "12 chapters missing" under the series' chapter count, which opens the
/// list of the numbers missing.
///
/// It only gave the count, and the reader was left to find the gaps in the
/// list by eye. Nothing is drawn when no number is missing.
class MissingChaptersLabel extends StatelessWidget {
  const MissingChaptersLabel({super.key, required this.manga});

  final Manga manga;

  @override
  Widget build(BuildContext context) {
    final ranges = manga.missingChapterRanges();
    final count = ranges.numberCount;
    if (count <= 0) return const SizedBox.shrink();
    final l10n = context.l10n;
    final anime = manga.itemType == ItemType.anime;
    return InkWell(
      onTap: () => showMissingChapters(context, manga, ranges),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              anime ? l10n.missing_episodes(count) : l10n.missing_chapters(count),
              style: TextStyle(fontSize: 12, color: Colors.red[400]),
            ),
          ),
          const SizedBox(width: 3),
          Icon(Icons.info_outline_rounded, size: 13, color: Colors.red[400]),
        ],
      ),
    );
  }
}

/// The numbers missing from [manga], as runs ("3, 7–9, 100").
Future<void> showMissingChapters(
  BuildContext context,
  Manga manga,
  List<ChapterNumberRange> ranges,
) {
  final l10n = context.l10n;
  final anime = manga.itemType == ItemType.anime;
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(anime ? 'Missing episodes' : 'Missing chapters'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // A long run of gaps scrolls rather than pushing the dialog off
          // the screen; the numbers can be copied.
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(dialogContext).height * 0.4,
            ),
            child: SingleChildScrollView(
              child: SelectableText(formatChapterNumberRanges(ranges)),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'These numbers have no chapter in this series. A chapter can be '
            'missing from the source, or the numbering can skip.',
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: Text(l10n.close),
        ),
      ],
    ),
  );
}
