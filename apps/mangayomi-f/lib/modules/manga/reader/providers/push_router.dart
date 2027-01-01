import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:mangayomi_core/models/chapter.dart';
import 'package:mangayomi_core/models/manga.dart';
import 'package:mangayomi_core/repositories/source_repository.dart';
import 'package:mangayomi_core/utils/extensions/manga_extensions.dart';
import 'package:mangayomi_core/utils/reader_chapter_navigation.dart';

Future<void> pushMangaReaderView({
  required BuildContext context,
  required Chapter chapter,
}) async {
  final sourceExist = sourceRepository.isNotEmptyActiveByItemTypeLangName(
    chapter.manga.value!.itemType,
    chapter.manga.value!.lang!,
    chapter.manga.value!.source!,
  );
  if (sourceExist || chapter.manga.value!.isLocalArchive!) {
    switch (chapter.manga.value!.itemType) {
      case ItemType.manga:
        await context.push('/mangaReaderView', extra: chapter.id!);
        break;
      case ItemType.anime:
        await context.push('/animePlayerView', extra: chapter.id!);
        break;
      case ItemType.novel:
        await context.push('/novelReaderView', extra: chapter.id!);
        break;
    }
  }
}

void pushReplacementMangaReaderView({
  required BuildContext context,
  required Chapter chapter,
}) {
  ReaderChapterNavigation.markNavigatingToChapter();
  try {
    switch (chapter.manga.value!.itemType) {
      case ItemType.manga:
        context.pushReplacement('/mangaReaderView', extra: chapter.id!);
        break;
      case ItemType.anime:
        context.pushReplacement('/animePlayerView', extra: chapter.id!);
        break;
      case ItemType.novel:
        context.pushReplacement('/novelReaderView', extra: chapter.id!);
        break;
    }
  } catch (_) {
    ReaderChapterNavigation.reset();
    rethrow;
  }
}

extension ChapterReaderExtension on Chapter {
  Future<void> pushToReaderView(
    BuildContext context, {
    bool ignoreIsRead = false,
  }) async {
    if (ignoreIsRead || !isRead!) {
      await pushMangaReaderView(context: context, chapter: this);
    } else {
      final filteredChaps = manga.value!.getChapterListForReading();
      bool exist = false;
      for (var filteredChap in filteredChaps) {
        if (filteredChap.toJson().toString() == toJson().toString()) {
          exist = true;
        }
        if (exist && !filteredChap.isRead!) {
          await pushMangaReaderView(context: context, chapter: filteredChap);
          break;
        }
      }
    }
  }
}
