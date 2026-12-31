import 'package:mangayomi_core/repositories/chapter_repository.dart';
import 'package:mangayomi_core/repositories/settings_repository.dart';
import 'package:mangayomi_core/models/chapter.dart';
import 'package:mangayomi_core/models/settings.dart';
import 'package:mangayomi_core/modules/reader_common/mixins/chapter_reader_settings_mixin.dart';
import 'package:mangayomi_core/modules/reader_common/mixins/chapter_controller_mixin.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
part 'novel_reader_controller_provider.g.dart';

@riverpod
class NovelReaderController extends _$NovelReaderController
    with ChapterControllerMixin, ChapterReaderSettingsMixin {
  @override
  void build({required Chapter chapter}) {
    _sessionChapter = chapterRepository.resolveForReading(chapter);
    ref.onDispose(chapterRepository.retainForReading(this.chapter));
  }

  Chapter? _sessionChapter;
  @override
  Chapter get chapter => _sessionChapter ?? super.chapter;

  // Keep incognitoMode as a final field (read once, not on every access).
  @override
  final bool incognitoMode = settingsRepository.current.incognitoMode!;

  // ---------------------------------------------------------------------------
  // Reader mode
  // ---------------------------------------------------------------------------

  ReaderMode getReaderMode() {
    final personalReaderModeList =
        getIsarSetting().personalReaderModeList ?? [];
    final personalReaderMode = personalReaderModeList.where(
      (element) => element.mangaId == getManga().id,
    );
    if (personalReaderMode.isNotEmpty) {
      return personalReaderMode.first.readerMode;
    }
    return ReaderMode.verticalContinuous;
  }

  void setReaderMode(ReaderMode newReaderMode) {
    final mangaId = getManga().id;
    settingsRepository.update((s) {
      final personalReaderModeList = <PersonalReaderMode>[
        for (final personalReaderMode in s.personalReaderModeList ?? [])
          if (personalReaderMode.mangaId != mangaId) personalReaderMode,
        PersonalReaderMode()
          ..mangaId = mangaId
          ..readerMode = newReaderMode,
      ];
      s.personalReaderModeList = personalReaderModeList;
    });
    onSettingsMutated();
  }

  // ---------------------------------------------------------------------------
  // Scroll-position tracking
  // ---------------------------------------------------------------------------

  void setChapterOffset(double newOffset, double maxOffset, bool save) {
    if (incognitoMode) return;
    final isRead = (newOffset / (maxOffset != 0 ? maxOffset : 1)) >= 0.9;
    if (isRead || save) {
      final ch = chapter;
      ch.isRead = isRead;
      ch.lastPageRead = (maxOffset != 0 ? newOffset / maxOffset : 0).toString();
      chapterRepository.save(ch);
    }
  }
}
