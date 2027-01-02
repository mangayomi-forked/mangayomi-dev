import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:shiori/shiori.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi_core/l10n/generated/app_localizations.dart';
import 'package:mangayomi_core/providers/reader_preferences_providers.dart';
import 'package:mangayomi_core/providers/reader_state_provider.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';

/// The reader's on/off settings, described once: what each is called, what
/// it says under its name, and the setting it reads and writes. The reader's
/// own sheet and Settings › Reader both draw them from here, so the two can
/// no longer drift apart in wording or behaviour, as they had in style.
enum ReaderSwitch {
  cropBorders,
  webtoonDisableZoomOut,
  webtoonDoubleTapZoom,
  navigateToPan,
  splitWidePages,
  splitTallImages,
  dualPageInvert,
  dualPageRotateToFit,
  dualPageRotateToFitInvert,
  doublePageSingleFirstPage,
  doublePageAuto,
  landscapeZoom,
  usePageTapZones,
  keepScreenOn,
  showPageGaps,
  flashOnPageChange,
  showNavigationOverlayOnStart,
  verticalChapterNavigator,
  verticalNavigatorOnLeft,
  showPageNumber,
  animatePageTransitions,
  markDuplicateChaptersRead,
  skipReadChapters,
  skipFilteredChapters,
  skipDuplicateChapters,
  warnMissingChapters,
  warnUnrecognizedChapters,
  volumeKeysPaging,
  volumeKeysInverted,
  showActionsOnLongTap,
  loadAheadOnlyOnWifi,
  showContentInCutout;

  String title(AppLocalizations l10n) => switch (this) {
    cropBorders => l10n.crop_borders,
    webtoonDisableZoomOut => l10n.webtoon_disable_zoom_out,
    webtoonDoubleTapZoom => l10n.webtoon_double_tap_zoom_enabled,
    navigateToPan => l10n.navigate_to_pan,
    splitWidePages => l10n.split_wide_pages,
    splitTallImages => l10n.split_tall_images,
    dualPageInvert => l10n.dual_page_invert,
    dualPageRotateToFit => l10n.dual_page_rotate_to_fit,
    dualPageRotateToFitInvert => l10n.dual_page_rotate_to_fit_invert,
    doublePageSingleFirstPage => l10n.double_page_single_first_page,
    doublePageAuto => l10n.double_page_auto,
    landscapeZoom => l10n.landscape_zoom,
    usePageTapZones => l10n.use_page_tap_zones,
    keepScreenOn => l10n.keep_screen_on,
    showPageGaps => l10n.show_page_gaps,
    flashOnPageChange => l10n.flash_on_page_change,
    showNavigationOverlayOnStart => l10n.show_navigation_overlay_on_start,
    verticalChapterNavigator => l10n.vertical_chapter_navigator,
    verticalNavigatorOnLeft => l10n.vertical_navigator_on_left,
    showPageNumber => l10n.show_page_number,
    animatePageTransitions => l10n.animate_page_transitions,
    markDuplicateChaptersRead => l10n.mark_duplicate_chapters_read,
    skipReadChapters => l10n.skip_read_chapters,
    skipFilteredChapters => l10n.skip_filtered_chapters,
    skipDuplicateChapters => l10n.skip_duplicate_chapters,
    warnMissingChapters => l10n.warn_missing_chapters,
    warnUnrecognizedChapters => l10n.warn_unrecognized_chapters,
    volumeKeysPaging => l10n.volume_keys_paging,
    volumeKeysInverted => l10n.volume_keys_inverted,
    showActionsOnLongTap => l10n.show_actions_on_long_tap,
    loadAheadOnlyOnWifi => l10n.load_ahead_only_on_wifi,
    showContentInCutout => l10n.show_content_in_cutout,
  };

  String? subtitle(AppLocalizations l10n) => switch (this) {
    loadAheadOnlyOnWifi => l10n.load_ahead_only_on_wifi_summary,
    navigateToPan => l10n.navigate_to_pan_subtitle,
    doublePageSingleFirstPage => l10n.double_page_single_first_page_subtitle,
    doublePageAuto => l10n.double_page_auto_subtitle,
    flashOnPageChange => l10n.flash_on_page_change_subtitle,
    splitTallImages => l10n.split_tall_images_subtitle,
    skipReadChapters => l10n.skip_read_chapters_subtitle,
    skipDuplicateChapters => l10n.skip_duplicate_chapters_subtitle,
    warnMissingChapters => l10n.warn_missing_chapters_subtitle,
    warnUnrecognizedChapters => l10n.warn_unrecognized_chapters_subtitle,
    // iOS can only watch the volume, and says what that does to it.
    volumeKeysPaging => Platform.isIOS ? l10n.volume_keys_paging_ios : null,
    _ => null,
  };

  bool watch(WidgetRef ref) => switch (this) {
    cropBorders => ref.watch(cropBordersStateProvider),
    webtoonDisableZoomOut => ref.watch(webtoonDisableZoomOutStateProvider),
    webtoonDoubleTapZoom => ref.watch(webtoonDoubleTapZoomEnabledStateProvider),
    navigateToPan => ref.watch(navigateToPanStateProvider),
    splitWidePages => ref.watch(splitWidePagesStateProvider),
    splitTallImages => ref.watch(splitTallImagesStateProvider),
    dualPageInvert => ref.watch(dualPageInvertStateProvider),
    dualPageRotateToFit => ref.watch(dualPageRotateToFitStateProvider),
    dualPageRotateToFitInvert => ref.watch(
      dualPageRotateToFitInvertStateProvider,
    ),
    doublePageSingleFirstPage => ref.watch(
      doublePageSingleFirstPageStateProvider,
    ),
    doublePageAuto => ref.watch(doublePageAutoStateProvider),
    landscapeZoom => ref.watch(landscapeZoomStateProvider),
    usePageTapZones => ref.watch(usePageTapZonesStateProvider),
    keepScreenOn => ref.watch(keepScreenOnReaderStateProvider),
    showPageGaps => ref.watch(showPageGapsStateProvider),
    flashOnPageChange => ref.watch(flashOnPageChangeStateProvider),
    showNavigationOverlayOnStart => ref.watch(
      showNavigationOverlayOnStartStateProvider,
    ),
    verticalChapterNavigator => ref.watch(
      readerVerticalNavigatorEnabledStateProvider,
    ),
    verticalNavigatorOnLeft => ref.watch(
      readerVerticalNavigatorOnLeftStateProvider,
    ),
    showPageNumber => ref.watch(showPagesNumberStateProvider),
    animatePageTransitions => ref.watch(animatePageTransitionsStateProvider),
    markDuplicateChaptersRead => ref.watch(
      autoReadDuplicateChaptersStateProvider,
    ),
    skipReadChapters => ref.watch(skipReadChaptersStateProvider),
    skipFilteredChapters => ref.watch(skipFilteredChaptersStateProvider),
    skipDuplicateChapters => ref.watch(skipDuplicateChaptersStateProvider),
    warnMissingChapters => ref.watch(warnMissingChaptersStateProvider),
    warnUnrecognizedChapters => ref.watch(
      warnUnrecognizedChaptersStateProvider,
    ),
    volumeKeysPaging => ref.watch(volumeKeysPagingStateProvider),
    volumeKeysInverted => ref.watch(volumeKeysInvertedStateProvider),
    showActionsOnLongTap => ref.watch(readerLongTapActionsStateProvider),
    loadAheadOnlyOnWifi => ref.watch(readerLoadAheadWifiOnlyStateProvider),
    showContentInCutout => ref.watch(readerShowContentInCutoutStateProvider),
  };

  void set(WidgetRef ref, bool value) {
    switch (this) {
      case cropBorders:
        ref.read(cropBordersStateProvider.notifier).set(value);
      case webtoonDisableZoomOut:
        ref.read(webtoonDisableZoomOutStateProvider.notifier).set(value);
      case webtoonDoubleTapZoom:
        ref.read(webtoonDoubleTapZoomEnabledStateProvider.notifier).set(value);
      case navigateToPan:
        ref.read(navigateToPanStateProvider.notifier).set(value);
      case splitWidePages:
        ref.read(splitWidePagesStateProvider.notifier).set(value);
      case splitTallImages:
        ref.read(splitTallImagesStateProvider.notifier).set(value);
      case dualPageInvert:
        ref.read(dualPageInvertStateProvider.notifier).set(value);
      case dualPageRotateToFit:
        ref.read(dualPageRotateToFitStateProvider.notifier).set(value);
      case dualPageRotateToFitInvert:
        ref.read(dualPageRotateToFitInvertStateProvider.notifier).set(value);
      case doublePageSingleFirstPage:
        ref.read(doublePageSingleFirstPageStateProvider.notifier).set(value);
      case doublePageAuto:
        ref.read(doublePageAutoStateProvider.notifier).set(value);
      case landscapeZoom:
        ref.read(landscapeZoomStateProvider.notifier).set(value);
      case usePageTapZones:
        ref.read(usePageTapZonesStateProvider.notifier).set(value);
      case keepScreenOn:
        ref.read(keepScreenOnReaderStateProvider.notifier).set(value);
      case showPageGaps:
        ref.read(showPageGapsStateProvider.notifier).set(value);
      case flashOnPageChange:
        ref.read(flashOnPageChangeStateProvider.notifier).set(value);
      case showNavigationOverlayOnStart:
        ref.read(showNavigationOverlayOnStartStateProvider.notifier).set(value);
      case verticalChapterNavigator:
        ref
            .read(readerVerticalNavigatorEnabledStateProvider.notifier)
            .set(value);
      case verticalNavigatorOnLeft:
        ref
            .read(readerVerticalNavigatorOnLeftStateProvider.notifier)
            .set(value);
      case showPageNumber:
        ref.read(showPagesNumberStateProvider.notifier).set(value);
      case animatePageTransitions:
        ref.read(animatePageTransitionsStateProvider.notifier).set(value);
      case markDuplicateChaptersRead:
        ref.read(autoReadDuplicateChaptersStateProvider.notifier).set(value);
      case skipReadChapters:
        ref.read(skipReadChaptersStateProvider.notifier).set(value);
      case skipFilteredChapters:
        ref.read(skipFilteredChaptersStateProvider.notifier).set(value);
      case skipDuplicateChapters:
        ref.read(skipDuplicateChaptersStateProvider.notifier).set(value);
      case warnMissingChapters:
        ref.read(warnMissingChaptersStateProvider.notifier).set(value);
      case warnUnrecognizedChapters:
        ref.read(warnUnrecognizedChaptersStateProvider.notifier).set(value);
      case volumeKeysPaging:
        ref.read(volumeKeysPagingStateProvider.notifier).set(value);
      case volumeKeysInverted:
        ref.read(volumeKeysInvertedStateProvider.notifier).set(value);
      case showActionsOnLongTap:
        ref.read(readerLongTapActionsStateProvider.notifier).set(value);
      case loadAheadOnlyOnWifi:
        ref.read(readerLoadAheadWifiOnlyStateProvider.notifier).set(value);
      case showContentInCutout:
        ref.read(readerShowContentInCutoutStateProvider.notifier).set(value);
    }
  }
}

/// One [ReaderSwitch] as a settings row.
class ReaderSwitchRow extends ConsumerWidget {
  const ReaderSwitchRow(this.option, {super.key});

  final ReaderSwitch option;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final subtitle = option.subtitle(l10n);
    return ShioriSwitchRow(
      value: option.watch(ref),
      title: option.title(l10n),
      subtitle: subtitle,
      onChanged: (value) => option.set(ref, value),
    );
  }
}
