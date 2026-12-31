import 'package:mangayomi_core/l10n/generated/app_localizations.dart';

/// One setting, or settings screen, that the search in Settings can find.
class SettingsEntry {
  const SettingsEntry({
    required this.title,
    required this.subtitle,
    required this.section,
    required this.route,
    this.extra,
  });

  final String Function(AppLocalizations) title;
  final String Function(AppLocalizations)? subtitle;

  /// The screen the setting lives on, shown as its path.
  final String Function(AppLocalizations) section;
  final String route;

  /// What the route needs to open the right place, such as a section.
  final Object? extra;
}

/// Every setting the search can find, by the screen that holds it.
///
/// Built from the titles of the settings screens' rows; a new row is found
/// once it is listed here.
final settingsIndex = <SettingsEntry>[
  // General.
  SettingsEntry(
    title: (l) => l.general,
    subtitle: null,
    section: (l) => l.general,
    route: '/general',
  ),
  SettingsEntry(
    title: (l) => l.auto_library_update,
    subtitle: (l) => l.auto_library_update_subtitle,
    section: (l) => l.general,
    route: '/general',
  ),
  SettingsEntry(
    title: (l) => l.auto_library_update_wifi_only,
    subtitle: (l) => l.auto_library_update_wifi_only_subtitle,
    section: (l) => l.general,
    route: '/general',
  ),
  SettingsEntry(
    title: (l) => l.skip_in_library_updates,
    subtitle: (l) => l.library_update_restrictions_subtitle,
    section: (l) => l.general,
    route: '/general',
  ),
  SettingsEntry(
    title: (l) => l.categories,
    subtitle: (l) => l.library_update_categories_details,
    section: (l) => l.general,
    route: '/general',
  ),
  SettingsEntry(
    title: (l) => l.library_update_refresh_metadata,
    subtitle: (l) => l.library_update_refresh_metadata_summary,
    section: (l) => l.general,
    route: '/general',
  ),
  SettingsEntry(
    title: (l) => l.dns_over_https,
    subtitle: null,
    section: (l) => l.general,
    route: '/general',
  ),
  SettingsEntry(
    title: (l) => l.dns_provider,
    subtitle: null,
    section: (l) => l.general,
    route: '/general',
  ),
  SettingsEntry(
    title: (l) => l.custom_dns,
    subtitle: null,
    section: (l) => l.general,
    route: '/general',
  ),
  SettingsEntry(
    title: (l) => l.custom_doh_url,
    subtitle: null,
    section: (l) => l.general,
    route: '/general',
  ),
  SettingsEntry(
    title: (l) => l.default_user_agent,
    subtitle: null,
    section: (l) => l.general,
    route: '/general',
  ),
  SettingsEntry(
    title: (l) => l.onboarding_replay,
    subtitle: (l) => l.onboarding_replay_subtitle,
    section: (l) => l.general,
    route: '/general',
  ),
  SettingsEntry(
    title: (l) => l.cloudflare_bypass_proxy,
    subtitle: null,
    section: (l) => l.general,
    route: '/general',
  ),
  SettingsEntry(
    title: (l) => l.recommendations_weights,
    subtitle: null,
    section: (l) => l.general,
    route: '/general',
  ),
  SettingsEntry(
    title: (l) => l.memory_overlay,
    subtitle: (l) => l.memory_overlay_subtitle,
    section: (l) => l.general,
    route: '/general',
  ),
  SettingsEntry(
    title: (l) => l.open_external_links_with,
    subtitle: null,
    section: (l) => l.general,
    route: '/general',
  ),
  SettingsEntry(
    title: (l) => l.show_nav_double_tap_tooltip,
    subtitle: (l) => l.show_nav_double_tap_tooltip_subtitle,
    section: (l) => l.general,
    route: '/general',
  ),
  SettingsEntry(
    title: (l) => l.new_chapters_on_updates_icon,
    subtitle: (l) => l.new_chapters_on_updates_icon_info,
    section: (l) => l.general,
    route: '/general',
  ),
  SettingsEntry(
    title: (l) => l.enable_discord_rpc,
    subtitle: null,
    section: (l) => l.general,
    route: '/general',
  ),
  SettingsEntry(
    title: (l) => l.hide_discord_rpc_incognito,
    subtitle: null,
    section: (l) => l.general,
    route: '/general',
  ),
  SettingsEntry(
    title: (l) => l.rpc_show_reading_watching_progress,
    subtitle: null,
    section: (l) => l.general,
    route: '/general',
  ),
  SettingsEntry(
    title: (l) => l.rpc_show_title,
    subtitle: null,
    section: (l) => l.general,
    route: '/general',
  ),
  SettingsEntry(
    title: (l) => l.rpc_show_cover_image,
    subtitle: null,
    section: (l) => l.general,
    route: '/general',
  ),

  // Appearance.
  SettingsEntry(
    title: (l) => l.appearance,
    subtitle: null,
    section: (l) => l.appearance,
    route: '/appearance',
  ),
  SettingsEntry(
    title: (l) => l.theme,
    subtitle: null,
    section: (l) => l.appearance,
    route: '/appearance',
  ),
  SettingsEntry(
    title: (l) => l.pure_black_dark_mode,
    subtitle: null,
    section: (l) => l.appearance,
    route: '/appearance',
  ),
  SettingsEntry(
    title: (l) => l.tv_home_beta,
    subtitle: (l) => l.tv_home_beta_subtitle,
    section: (l) => l.appearance,
    route: '/appearance',
  ),
  SettingsEntry(
    title: (l) => l.app_ui_scale,
    subtitle: (l) => l.app_ui_scale_subtitle,
    section: (l) => l.appearance,
    route: '/appearance',
  ),
  SettingsEntry(
    title: (l) => l.app_language,
    subtitle: null,
    section: (l) => l.appearance,
    route: '/appearance',
  ),
  SettingsEntry(
    title: (l) => l.font,
    subtitle: null,
    section: (l) => l.appearance,
    route: '/appearance',
  ),
  SettingsEntry(
    title: (l) => l.floating_navigation_bar,
    subtitle: (l) => l.floating_navigation_bar_description,
    section: (l) => l.appearance,
    route: '/appearance',
  ),
  SettingsEntry(
    title: (l) => l.show_images_in_descriptions,
    subtitle: null,
    section: (l) => l.appearance,
    route: '/appearance',
  ),
  SettingsEntry(
    title: (l) => l.reorder_navigation,
    subtitle: (l) => l.reorder_navigation_description,
    section: (l) => l.appearance,
    route: '/appearance',
  ),
  SettingsEntry(
    title: (l) => l.relative_timestamp,
    subtitle: null,
    section: (l) => l.appearance,
    route: '/appearance',
  ),
  SettingsEntry(
    title: (l) => l.date_format,
    subtitle: null,
    section: (l) => l.appearance,
    route: '/appearance',
  ),

  // Reorder navigation.
  SettingsEntry(
    title: (l) => l.reorder_navigation,
    subtitle: null,
    section: (l) => l.reorder_navigation,
    route: '/customNavigationSettings',
  ),
  SettingsEntry(
    title: (l) => l.anime_only_tv_layout,
    subtitle: null,
    section: (l) => l.reorder_navigation,
    route: '/customNavigationSettings',
  ),
  SettingsEntry(
    title: (l) => l.merge_library_nav_mobile,
    subtitle: null,
    section: (l) => l.reorder_navigation,
    route: '/customNavigationSettings',
  ),

  // Reader.
  SettingsEntry(
    title: (l) => l.reader,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.default_reading_mode,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.scale_type,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.background_color,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.page_preload_amount,
    subtitle: (l) => l.page_preload_amount_subtitle,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.double_tap_animation_speed,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.fullscreen,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.animate_page_transitions,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.crop_borders,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.navigate_to_pan,
    subtitle: (l) => l.navigate_to_pan_subtitle,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.webtoon_disable_zoom_out,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.webtoon_double_tap_zoom_enabled,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.show_page_gaps,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.split_tall_images,
    subtitle: (l) => l.split_tall_images_subtitle,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.keep_screen_on,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.mark_duplicate_chapters_read,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.skip_read_chapters,
    subtitle: (l) => l.skip_read_chapters_subtitle,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.skip_filtered_chapters,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.skip_duplicate_chapters,
    subtitle: (l) => l.skip_duplicate_chapters_subtitle,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.warn_missing_chapters,
    subtitle: (l) => l.warn_missing_chapters_subtitle,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.show_page_number,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.show_content_in_cutout,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.load_ahead_only_on_wifi,
    subtitle: (l) => l.load_ahead_only_on_wifi_summary,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.split_wide_pages,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.dual_page_invert,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.dual_page_rotate_to_fit,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.dual_page_rotate_to_fit_invert,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.double_page_single_first_page,
    subtitle: (l) => l.double_page_single_first_page_subtitle,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.double_page_auto,
    subtitle: (l) => l.double_page_auto_subtitle,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.landscape_zoom,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.zoom_start_position,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.zoom_start_left,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.zoom_start_right,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.zoom_start_center,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.use_page_tap_zones,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.navigation_layout,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.tapping_inversion,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.tapping_inversion_none,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.tapping_inversion_horizontal,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.tapping_inversion_vertical,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.tapping_inversion_both,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.reader_hide_threshold,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.show_navigation_overlay_on_start,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.show_actions_on_long_tap,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.vertical_chapter_navigator,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.vertical_navigator_on_left,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.vertical_navigator_height,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.volume_keys_paging,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.volume_keys_inverted,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.flash_on_page_change,
    subtitle: (l) => l.flash_on_page_change_subtitle,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.flash_color,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.chapter_swipe_start,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => l.chapter_swipe_end,
    subtitle: null,
    section: (l) => l.reader,
    route: '/readerMode',
  ),
  SettingsEntry(
    title: (l) => '${l.novel} ${l.reader}',
    subtitle: null,
    section: (l) => l.reader,
    route: '/novelReaderMode',
  ),

  // Player.
  SettingsEntry(
    title: (l) => l.player,
    subtitle: null,
    section: (l) => l.player,
    route: '/playerOverview',
  ),
  SettingsEntry(
    title: (l) => l.tv_player_beta,
    subtitle: (l) => l.tv_player_beta_subtitle,
    section: (l) => l.player,
    route: '/playerOverview',
  ),
  SettingsEntry(
    title: (l) => l.internal_player,
    subtitle: (l) => l.internal_player_info,
    section: (l) => l.player,
    route: '/playerMode',
  ),
  SettingsEntry(
    title: (l) => l.default_subtitle_language,
    subtitle: null,
    section: (l) => l.player,
    route: '/playerMode',
  ),
  SettingsEntry(
    title: (l) => l.subtitles_on_by_default,
    subtitle: (l) => l.subtitles_on_by_default_info,
    section: (l) => l.player,
    route: '/playerMode',
  ),
  SettingsEntry(
    title: (l) => l.markEpisodeAsSeenSetting,
    subtitle: null,
    section: (l) => l.player,
    route: '/playerMode',
  ),
  SettingsEntry(
    title: (l) => l.default_skip_intro_length,
    subtitle: null,
    section: (l) => l.player,
    route: '/playerMode',
  ),
  SettingsEntry(
    title: (l) => l.default_skip_forward_skip_length,
    subtitle: null,
    section: (l) => l.player,
    route: '/playerMode',
  ),
  SettingsEntry(
    title: (l) => l.default_playback_speed_length,
    subtitle: null,
    section: (l) => l.player,
    route: '/playerMode',
  ),
  SettingsEntry(
    title: (l) => l.use_libass,
    subtitle: (l) => l.use_libass_info,
    section: (l) => l.player,
    route: '/playerMode',
  ),
  SettingsEntry(
    title: (l) => l.enable_aniskip,
    subtitle: null,
    section: (l) => l.player,
    route: '/playerMode',
  ),
  SettingsEntry(
    title: (l) => l.enable_auto_skip,
    subtitle: null,
    section: (l) => l.player,
    route: '/playerMode',
  ),
  SettingsEntry(
    title: (l) => l.aniskip_button_timeout,
    subtitle: null,
    section: (l) => l.player,
    route: '/playerMode',
  ),
  SettingsEntry(
    title: (l) => l.full_screen_player,
    subtitle: (l) => l.full_screen_player_info,
    section: (l) => l.player,
    route: '/playerMode',
  ),
  SettingsEntry(
    title: (l) => l.forceLandscapeMode,
    subtitle: (l) => l.forceLandscapeModeSubtitle,
    section: (l) => l.player,
    route: '/playerMode',
  ),
  SettingsEntry(
    title: (l) => l.remember_volume,
    subtitle: (l) => l.remember_volume_info,
    section: (l) => l.player,
    route: '/playerMode',
  ),
  SettingsEntry(
    title: (l) => l.remember_brightness,
    subtitle: (l) => l.remember_brightness_info,
    section: (l) => l.player,
    route: '/playerMode',
  ),
  SettingsEntry(
    title: (l) => l.keyboard_shortcuts,
    subtitle: null,
    section: (l) => l.keyboard_shortcuts,
    route: '/keyboardShortcuts',
  ),

  // Decoder.
  SettingsEntry(
    title: (l) => l.decoder,
    subtitle: null,
    section: (l) => l.decoder,
    route: '/playerDecoderScreen',
  ),
  SettingsEntry(
    title: (l) => l.enable_hardware_accel,
    subtitle: (l) => l.enable_hardware_accel_info,
    section: (l) => l.decoder,
    route: '/playerDecoderScreen',
  ),
  SettingsEntry(
    title: (l) => l.hwdec,
    subtitle: null,
    section: (l) => l.decoder,
    route: '/playerDecoderScreen',
  ),
  SettingsEntry(
    title: (l) => l.enable_gpu_next,
    subtitle: (l) => l.enable_gpu_next_info,
    section: (l) => l.decoder,
    route: '/playerDecoderScreen',
  ),
  SettingsEntry(
    title: (l) => l.debanding,
    subtitle: null,
    section: (l) => l.decoder,
    route: '/playerDecoderScreen',
  ),
  SettingsEntry(
    title: (l) => l.use_yuv420p,
    subtitle: (l) => l.use_yuv420p_info,
    section: (l) => l.decoder,
    route: '/playerDecoderScreen',
  ),

  // Video and audio.
  SettingsEntry(
    title: (l) => l.video_audio,
    subtitle: null,
    section: (l) => l.video_audio,
    route: '/playerAudioScreen',
  ),
  SettingsEntry(
    title: (l) => l.audio_preferred_languages,
    subtitle: (l) => l.audio_preferred_languages_info,
    section: (l) => l.video_audio,
    route: '/playerAudioScreen',
  ),
  SettingsEntry(
    title: (l) => l.audio_delay,
    subtitle: (l) => l.audio_delay_subtitle,
    section: (l) => l.video_audio,
    route: '/playerAudioScreen',
  ),
  SettingsEntry(
    title: (l) => l.enable_audio_pitch_correction,
    subtitle: (l) => l.enable_audio_pitch_correction_info,
    section: (l) => l.video_audio,
    route: '/playerAudioScreen',
  ),
  SettingsEntry(
    title: (l) => l.audio_channels,
    subtitle: null,
    section: (l) => l.video_audio,
    route: '/playerAudioScreen',
  ),
  SettingsEntry(
    title: (l) => l.volume_boost_cap,
    subtitle: null,
    section: (l) => l.video_audio,
    route: '/playerAudioScreen',
  ),

  // Advanced player.
  SettingsEntry(
    title: (l) => l.advanced,
    subtitle: null,
    section: (l) => l.advanced,
    route: '/playerAdvancedScreen',
  ),
  SettingsEntry(
    title: (l) => l.enable_mpv,
    subtitle: null,
    section: (l) => l.advanced,
    route: '/playerAdvancedScreen',
  ),
  SettingsEntry(
    title: (l) => l.mpv_redownload,
    subtitle: (l) => l.mpv_redownload_info,
    section: (l) => l.advanced,
    route: '/playerAdvancedScreen',
  ),

  // Custom buttons.
  SettingsEntry(
    title: (l) => l.custom_buttons,
    subtitle: (l) => l.custom_buttons_info,
    section: (l) => l.player,
    route: '/customButtonScreen',
  ),

  // Downloads.
  SettingsEntry(
    title: (l) => l.downloads,
    subtitle: null,
    section: (l) => l.downloads,
    route: '/downloads',
  ),
  SettingsEntry(
    title: (l) => l.only_on_wifi,
    subtitle: null,
    section: (l) => l.downloads,
    route: '/downloads',
  ),
  SettingsEntry(
    title: (l) => l.save_as_cbz_archive,
    subtitle: null,
    section: (l) => l.downloads,
    route: '/downloads',
  ),
  SettingsEntry(
    title: (l) => l.delete_download_after_reading,
    subtitle: null,
    section: (l) => l.downloads,
    route: '/downloads',
  ),
  SettingsEntry(
    title: (l) => l.download_new_chapters,
    subtitle: (l) => l.download_new_chapters_info,
    section: (l) => l.downloads,
    route: '/downloads',
  ),
  SettingsEntry(
    title: (l) => l.download_new_chapters_in_categories,
    subtitle: null,
    section: (l) => l.downloads,
    route: '/downloads',
  ),
  SettingsEntry(
    title: (l) => l.download_new_chapters_not_in_categories,
    subtitle: null,
    section: (l) => l.downloads,
    route: '/downloads',
  ),
  SettingsEntry(
    title: (l) => l.download_ahead,
    subtitle: (l) => l.download_ahead_subtitle,
    section: (l) => l.downloads,
    route: '/downloads',
  ),
  SettingsEntry(
    title: (l) => l.allow_concurrent_downloads,
    subtitle: (l) => l.allow_concurrent_downloads_subtitle,
    section: (l) => l.downloads,
    route: '/downloads',
  ),
  SettingsEntry(
    title: (l) => l.concurrent_downloads,
    subtitle: null,
    section: (l) => l.downloads,
    route: '/downloads',
  ),
  SettingsEntry(
    title: (l) => l.download_delay,
    subtitle: (l) => l.download_delay_subtitle,
    section: (l) => l.downloads,
    route: '/downloads',
  ),
  SettingsEntry(
    title: (l) => l.download_location,
    subtitle: (l) => l.download_location_info,
    section: (l) => l.downloads,
    route: '/downloads',
  ),
  SettingsEntry(
    title: (l) => l.add_local_folder,
    subtitle: null,
    section: (l) => l.downloads,
    route: '/downloads',
  ),
  SettingsEntry(
    title: (l) => l.rescan_local_folder,
    subtitle: null,
    section: (l) => l.downloads,
    route: '/downloads',
  ),
  SettingsEntry(
    title: (l) => l.name,
    subtitle: null,
    section: (l) => l.downloads,
    route: '/downloads',
  ),
  SettingsEntry(
    title: (l) => l.local_folder_structure,
    subtitle: null,
    section: (l) => l.downloads,
    route: '/downloads',
  ),
  SettingsEntry(
    title: (l) => l.delete,
    subtitle: null,
    section: (l) => l.downloads,
    route: '/downloads',
  ),

  // Tracking.
  SettingsEntry(
    title: (l) => l.tracking,
    subtitle: null,
    section: (l) => l.tracking,
    route: '/track',
  ),
  SettingsEntry(
    title: (l) => l.updateProgressAfterReading,
    subtitle: null,
    section: (l) => l.tracking,
    route: '/track',
  ),
  SettingsEntry(
    title: (l) => l.local_tracking,
    subtitle: (l) => l.local_tracking_desc,
    section: (l) => l.tracking,
    route: '/track',
  ),
  SettingsEntry(
    title: (l) => l.manage_trackers,
    subtitle: null,
    section: (l) => l.tracking,
    route: '/manageTrackers',
  ),

  // Syncing.
  SettingsEntry(
    title: (l) => l.syncing,
    subtitle: null,
    section: (l) => l.syncing,
    route: '/sync',
  ),
  SettingsEntry(
    title: (l) => l.sync_on,
    subtitle: null,
    section: (l) => l.syncing,
    route: '/sync',
  ),
  SettingsEntry(
    title: (l) => l.sync_auto,
    subtitle: null,
    section: (l) => l.syncing,
    route: '/sync',
  ),
  SettingsEntry(
    title: (l) => l.sync_server,
    subtitle: null,
    section: (l) => l.syncing,
    route: '/sync',
  ),
  SettingsEntry(
    title: (l) => l.sync_button_sync,
    subtitle: null,
    section: (l) => l.syncing,
    route: '/sync',
  ),
  SettingsEntry(
    title: (l) => l.sync_button_upload,
    subtitle: null,
    section: (l) => l.syncing,
    route: '/sync',
  ),
  SettingsEntry(
    title: (l) => l.sync_button_download,
    subtitle: null,
    section: (l) => l.syncing,
    route: '/sync',
  ),

  // Browse.
  SettingsEntry(
    title: (l) => l.browse,
    subtitle: null,
    section: (l) => l.browse,
    route: '/browseS',
  ),
  SettingsEntry(
    title: (l) => l.anime_only_beta,
    subtitle: (l) => l.anime_only_browse_subtitle,
    section: (l) => l.browse,
    route: '/browseS',
  ),
  SettingsEntry(
    title: (l) => l.hide_library_entries,
    subtitle: null,
    section: (l) => l.browse,
    route: '/browseS',
  ),
  SettingsEntry(
    title: (l) => l.allowed_content_warnings,
    subtitle: null,
    section: (l) => l.browse,
    route: '/browseS',
  ),
  SettingsEntry(
    title: (l) => l.apply_content_warnings_to_installed,
    subtitle: (l) => l.apply_content_warnings_to_installed_summary,
    section: (l) => l.browse,
    route: '/browseS',
  ),
  SettingsEntry(
    title: (l) => l.manga_extensions_repo,
    subtitle: (l) => l.manage_manga_repo_urls,
    section: (l) => l.browse,
    route: '/browseS',
  ),
  SettingsEntry(
    title: (l) => l.anime_extensions_repo,
    subtitle: (l) => l.manage_anime_repo_urls,
    section: (l) => l.browse,
    route: '/browseS',
  ),
  SettingsEntry(
    title: (l) => l.novel_extensions_repo,
    subtitle: (l) => l.manage_novel_repo_urls,
    section: (l) => l.browse,
    route: '/browseS',
  ),
  SettingsEntry(
    title: (l) => l.check_for_extension_updates,
    subtitle: null,
    section: (l) => l.browse,
    route: '/browseS',
  ),
  SettingsEntry(
    title: (l) => l.auto_extensions_updates,
    subtitle: (l) => l.auto_extensions_updates_subtitle,
    section: (l) => l.browse,
    route: '/browseS',
  ),
  SettingsEntry(
    title: (l) => l.developer_mode,
    subtitle: (l) => l.developer_mode_subtitle,
    section: (l) => l.browse,
    route: '/browseS',
  ),
  SettingsEntry(
    title: (l) => l.only_include_pinned_sources,
    subtitle: null,
    section: (l) => l.browse,
    route: '/browseS',
  ),
  SettingsEntry(
    title: (l) => l.nsfw_sources_show,
    subtitle: (l) => l.nsfw_sources_info,
    section: (l) => l.browse,
    route: '/browseS',
  ),
  SettingsEntry(
    title: (l) => l.clear_all_sources,
    subtitle: null,
    section: (l) => l.browse,
    route: '/browseS',
  ),
  SettingsEntry(
    title: (l) => l.android_proxy_server_mihon,
    subtitle: (l) => l.m_extension_server_description,
    section: (l) => l.browse,
    route: '/extensionServer',
  ),

  // Data and storage.
  SettingsEntry(
    title: (l) => l.data_and_storage,
    subtitle: null,
    section: (l) => l.data_and_storage,
    route: '/dataAndStorage',
  ),
  SettingsEntry(
    title: (l) => l.download_location,
    subtitle: (l) => l.download_location_info,
    section: (l) => l.data_and_storage,
    route: '/dataAndStorage',
  ),
  SettingsEntry(
    title: (l) => l.create_backup,
    subtitle: null,
    section: (l) => l.data_and_storage,
    route: '/dataAndStorage',
  ),
  SettingsEntry(
    title: (l) => l.restore_backup,
    subtitle: null,
    section: (l) => l.data_and_storage,
    route: '/dataAndStorage',
  ),
  SettingsEntry(
    title: (l) => l.roll_back_last_change,
    subtitle: null,
    section: (l) => l.data_and_storage,
    route: '/dataAndStorage',
  ),
  SettingsEntry(
    title: (l) => l.backup_frequency,
    subtitle: null,
    section: (l) => l.data_and_storage,
    route: '/dataAndStorage',
  ),
  SettingsEntry(
    title: (l) => l.auto_backup_retention,
    subtitle: null,
    section: (l) => l.data_and_storage,
    route: '/dataAndStorage',
  ),
  SettingsEntry(
    title: (l) => l.backups,
    subtitle: null,
    section: (l) => l.data_and_storage,
    route: '/backups',
  ),
  SettingsEntry(
    title: (l) => l.backup_location,
    subtitle: null,
    section: (l) => l.data_and_storage,
    route: '/dataAndStorage',
  ),
  SettingsEntry(
    title: (l) => l.encrypt_backups,
    subtitle: (l) => l.encrypt_backups_info,
    section: (l) => l.data_and_storage,
    route: '/dataAndStorage',
  ),
  SettingsEntry(
    title: (l) => l.compression_level,
    subtitle: null,
    section: (l) => l.data_and_storage,
    route: '/dataAndStorage',
  ),
  SettingsEntry(
    title: (l) => l.missing_source_check_title,
    subtitle: (l) => l.missing_source_check_subtitle,
    section: (l) => l.data_and_storage,
    route: '/dataAndStorage',
  ),
  SettingsEntry(
    title: (l) => l.merge_manga_title,
    subtitle: (l) => l.merge_manga_subtitle,
    section: (l) => l.data_and_storage,
    route: '/dataAndStorage',
  ),
  SettingsEntry(
    title: (l) => l.delete_source_title,
    subtitle: (l) => l.delete_source_subtitle,
    section: (l) => l.data_and_storage,
    route: '/dataAndStorage',
  ),
  SettingsEntry(
    title: (l) => l.clear_chapter_and_episode_cache,
    subtitle: null,
    section: (l) => l.data_and_storage,
    route: '/dataAndStorage',
  ),
  SettingsEntry(
    title: (l) => l.clear_chapter_or_episode_cache_on_app_launch,
    subtitle: null,
    section: (l) => l.data_and_storage,
    route: '/dataAndStorage',
  ),
  SettingsEntry(
    title: (l) => l.clean_database,
    subtitle: (l) => l.clean_database_desc,
    section: (l) => l.data_and_storage,
    route: '/dataAndStorage',
  ),
  SettingsEntry(
    title: (l) => l.clear_library,
    subtitle: (l) => l.clear_library_desc,
    section: (l) => l.data_and_storage,
    route: '/dataAndStorage',
  ),
  SettingsEntry(
    title: (l) => l.clear_local_library,
    subtitle: (l) => l.clear_local_library_desc,
    section: (l) => l.data_and_storage,
    route: '/dataAndStorage',
  ),
  SettingsEntry(
    title: (l) => l.reindex_downloads,
    subtitle: (l) => l.reindex_downloads_summary,
    section: (l) => l.data_and_storage,
    route: '/dataAndStorage',
  ),
  SettingsEntry(
    title: (l) => l.clear_cookies,
    subtitle: null,
    section: (l) => l.data_and_storage,
    route: '/dataAndStorage',
  ),
  SettingsEntry(
    title: (l) => l.clear_webview_data,
    subtitle: null,
    section: (l) => l.data_and_storage,
    route: '/dataAndStorage',
  ),
  SettingsEntry(
    title: (l) => l.reset_series_reader_settings,
    subtitle: (l) => l.reset_series_reader_settings_summary,
    section: (l) => l.data_and_storage,
    route: '/dataAndStorage',
  ),

  // Categories.
  SettingsEntry(
    title: (l) => l.categories,
    subtitle: null,
    section: (l) => l.categories,
    route: '/categories',
    extra: (false, 0),
  ),
  SettingsEntry(
    title: (l) => l.default_category,
    subtitle: null,
    section: (l) => l.categories,
    route: '/categories',
    extra: (false, 0),
  ),

  // Security.
  SettingsEntry(
    title: (l) => l.security,
    subtitle: null,
    section: (l) => l.security,
    route: '/security',
  ),
  SettingsEntry(
    title: (l) => l.app_lock,
    subtitle: (l) => l.app_lock_description,
    section: (l) => l.security,
    route: '/security',
  ),
  SettingsEntry(
    title: (l) => l.lock_after,
    subtitle: null,
    section: (l) => l.security,
    route: '/security',
  ),
  SettingsEntry(
    title: (l) => l.secure_screen,
    subtitle: null,
    section: (l) => l.security,
    route: '/security',
  ),
  SettingsEntry(
    title: (l) => l.hide_notification_content,
    subtitle: null,
    section: (l) => l.security,
    route: '/security',
  ),
];
