import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi_core/models/manga.dart';
import 'package:mangayomi_core/models/settings.dart';
import 'package:mangayomi_core/repositories/history_repository.dart';
import 'package:mangayomi_core/modules/more/providers/incognito_mode_state_provider.dart';
import 'package:mangayomi_core/utils/extensions/build_context_extensions.dart';
import 'package:mangayomi/modules/manga/reader/providers/push_router.dart';
import 'package:mangayomi_core/utils/extensions/manga_extensions.dart';

class ContinueReaderButton extends ConsumerWidget {
  final Manga entry;
  final Settings settings;

  const ContinueReaderButton({
    super.key,
    required this.entry,
    required this.settings,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Nothing left to read (caught up, or no chapters yet): no button. Uses
    // the same scanlator-aware count as the unread badge, so the two agree.
    if (entry.unreadChaptersCount(settings) == 0) {
      return const SizedBox.shrink();
    }
    // The button looks the same regardless of history, so the last-read
    // chapter is resolved on tap — a live watch per grid cell made scrolling
    // large libraries churn dozens of query subscriptions.
    return GestureDetector(
      onTap: () => _resume(context, ref),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(5),
          color: context.primaryColor.withValues(alpha: 0.9),
        ),
        child: const Padding(
          padding: EdgeInsets.all(7),
          child: Icon(Icons.play_arrow, size: 19, color: Colors.white),
        ),
      ),
    );
  }

  void _resume(BuildContext context, WidgetRef ref) {
    final incognitoMode = ref.read(incognitoModeStateProvider);
    final history = incognitoMode
        ? null
        : historyRepository.findByMangaId(entry.id!);
    if (history != null && !history.chapter.isLoaded) {
      history.chapter.loadSync();
    }
    final lastReadChapter = history?.chapter.value;
    // Reopen the chapter in progress; once it is finished, move on to the
    // first unread one instead of landing on the last page of a read chapter.
    final chapter = lastReadChapter != null && !(lastReadChapter.isRead ?? false)
        ? lastReadChapter
        : entry
              .getChapterListForReading()
              .firstWhere(
                (c) => !(c.isRead ?? false),
                orElse: () => entry.chapters.first,
              );
    chapter.pushToReaderView(context);
  }
}
