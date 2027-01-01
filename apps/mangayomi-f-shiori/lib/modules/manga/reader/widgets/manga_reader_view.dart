import 'package:mangayomi/modules/manga/reader/reader_view.dart';
import 'package:mangayomi/modules/reader_common/widgets/chapter_bar_title.dart';
import 'package:mangayomi/modules/reader_common/widgets/reader_app_bar.dart';
import 'package:mangayomi/modules/widgets/error_state.dart';
import 'package:mangayomi/modules/widgets/progress_center.dart';
import 'package:mangayomi_core/models/chapter.dart';
import 'package:mangayomi_core/modules/manga/reader/providers/manga_reader_provider.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi_core/providers/reader_state_provider.dart';
import 'package:mangayomi_core/repositories/chapter_repository.dart';
import 'package:mangayomi_core/services/chapter_cache.dart';
import 'package:mangayomi_core/services/get_chapter_pages.dart';
import 'package:mangayomi_core/utils/platform_utils.dart';
import 'package:mangayomi_core/utils/reader_chapter_navigation.dart';
import 'package:mangayomi_core/utils/system_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shiori/shiori.dart';

class MangaReaderView extends ConsumerWidget {
  final int chapterId;
  const MangaReaderView({super.key, required this.chapterId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = l10nLocalizations(context)!;
    final chapterData = ref.watch(mangaReaderProvider(chapterId));
    // The chapter as stored, for the bar and the way to the web while its
    // pages are not there yet.
    final stored = chapterRepository.findByIdSync(chapterId);
    Future<void> retry() async {
      final chapter = await chapterRepository.findById(chapterId);
      if (chapter != null) {
        await ChapterCache().remove(chapter);
        ref.invalidate(getChapterPagesProvider(chapter: chapter));
      }
      ref.invalidate(mangaReaderProvider(chapterId));
    }

    // The source's own page for the chapter, where a reader can see why it
    // gives nothing; local archives have none.
    final webView =
        stored == null || (stored.manga.value?.isLocalArchive ?? true)
        ? null
        : buildWebViewData(stored);
    void openWebView() => context.push("/mangawebview", extra: webView);

    final Widget content;
    if (chapterData.isRefreshing || chapterData.isReloading) {
      content = scaffoldWith(context, ref, stored, const ProgressCenter());
    } else {
      content = chapterData.when(
        loading: () =>
            scaffoldWith(context, ref, stored, const ProgressCenter()),
        error: (error, _) {
          if (chapterData.isRefreshing || chapterData.isReloading) {
            return scaffoldWith(context, ref, stored, const ProgressCenter());
          }
          return scaffoldWith(
            context,
            ref,
            stored,
            ErrorState(
              detail: error.toString(),
              onRetry: retry,
              secondaryLabel: webView == null ? null : l10n.webview,
              secondaryIcon: Symbols.public_rounded,
              onSecondary: webView == null ? null : openWebView,
            ),
          );
        },
        data: (data) {
          final chapter = data.chapter;
          final model = data.pages;

          if (model.pageUrls.isEmpty &&
              !(chapter.manga.value?.isLocalArchive ?? false)) {
            // No pages is a failure like another: say so, and offer to try
            // again or to look at the source's page.
            return scaffoldWith(
              context,
              ref,
              chapter,
              ErrorState(
                message: l10n.error_no_pages_available,
                onRetry: retry,
                secondaryLabel: webView == null ? null : l10n.webview,
                secondaryIcon: Symbols.public_rounded,
                onSecondary: webView == null ? null : openWebView,
              ),
              restoreUi: true,
            );
          }

          return MangaChapterPageGallery(
            chapter: chapter,
            chapterUrlModel: model,
          );
        },
      );
    }
    if (!isDesktop) return content;
    return DesktopFullScreenScope(
      enterFullScreen: ref.read(fullScreenReaderStateProvider),
      keepFullScreenOnPop: () => ReaderChapterNavigation.isNavigatingToChapter,
      child: content,
    );
  }

  /// The loading, failure and no-page states, under a bar that says which
  /// chapter is being opened, as the reader's own top bar does.
  Widget scaffoldWith(
    BuildContext context,
    WidgetRef ref,
    Chapter? chapter,
    Widget body, {
    bool restoreUi = false,
  }) {
    return Scaffold(
      backgroundColor: context.shiori.color.ink0,
      appBar: AppBar(
        titleSpacing: 0,
        centerTitle: false,
        title: ChapterBarTitle(chapter: chapter),
        // scaffoldWith is only the loading / error / no-pages states, whose
        // bodies have nothing focusable. Without this the d-pad has no starting
        // point on TV and cannot even reach the back button. IconButton, not
        // BackButton, because only IconButton takes autofocus.
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          autofocus: isTv,
          icon: const BackButtonIcon(),
          onPressed: () {
            if (restoreUi) {
              restoreSystemUI();
            }
            Navigator.of(context).pop();
          },
        ),
      ),
      body: body,
    );
  }
}
