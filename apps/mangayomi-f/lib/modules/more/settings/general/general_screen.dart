import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi/main.dart';
import 'package:mangayomi_core/modules/more/settings/general/providers/memory_probe_provider.dart';
import 'package:mangayomi_core/models/settings.dart';
import 'package:mangayomi_core/modules/more/providers/algorithm_weights_state_provider.dart';
import 'package:mangayomi_core/modules/more/settings/browse/providers/browse_state_provider.dart';
import 'package:mangayomi_core/modules/more/settings/general/providers/general_state_provider.dart';
import 'package:mangayomi_core/modules/more/settings/general/providers/library_update_restrictions_provider.dart';
import 'package:mangayomi_core/providers/show_updates_badge_state_provider.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi_core/modules/more/settings/general/providers/doh_provider_notifier.dart';
import 'package:mangayomi_core/services/external_browser.dart';
import 'package:mangayomi_core/services/http/doh/doh_custom_store.dart';
import 'package:mangayomi_core/services/http/cf_proxy_store.dart';
import 'package:mangayomi_core/services/library_updater.dart';
import 'package:mangayomi_core/services/http/doh/doh_providers.dart';
import 'package:mangayomi_core/utils/extensions/build_context_extensions.dart';
import 'package:super_sliver_list/super_sliver_list.dart';
import 'package:mangayomi/modules/widgets/tv_escapable_slider.dart';
import 'package:mangayomi_core/utils/platform_utils.dart';
import 'package:mangayomi/modules/onboarding/providers/onboarding_state_provider.dart';
import 'package:mangayomi/modules/more/widgets/outlined_field_decoration.dart';
import 'package:mangayomi_core/models/category.dart';
import 'package:mangayomi_core/providers/library_update_categories_provider.dart';
import 'package:mangayomi_core/repositories/category_repository.dart';

enum _CategoryUpdateState { neutral, included, excluded }

class GeneralScreen extends ConsumerStatefulWidget {
  const GeneralScreen({super.key});

  @override
  ConsumerState<GeneralScreen> createState() => _GeneralStateScreen();
}

class _GeneralStateScreen extends ConsumerState<GeneralScreen> {
  int _genre = 0;
  int _setting = 0;
  int _synopsis = 0;
  int _theme = 0;

  @override
  void initState() {
    super.initState();
    // The browser list is cached across the app for the cost of every external
    // link; clear it here so a browser installed since the last visit shows.
    ExternalBrowser.refreshAvailable();
    final algorithmWeights = ref.read(algorithmWeightsStateProvider);
    _genre = algorithmWeights.genre!;
    _setting = algorithmWeights.setting!;
    _synopsis = algorithmWeights.synopsis!;
    _theme = algorithmWeights.theme!;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = l10nLocalizations(context);
    final customDns = ref.watch(customDnsStateProvider);
    final userAgent = ref.watch(userAgentStateProvider);
    final enableDiscordRpc = ref.watch(enableDiscordRpcStateProvider);
    final hideDiscordRpcInIncognito = ref.watch(
      hideDiscordRpcInIncognitoStateProvider,
    );
    final rpcShowReadingWatchingProgress = ref.watch(
      rpcShowReadingWatchingProgressStateProvider,
    );
    final rpcShowTitleState = ref.watch(rpcShowTitleStateProvider);
    final rpcShowCoverImage = ref.watch(rpcShowCoverImageStateProvider);
    final showNavDoubleTapTooltip = ref.watch(
      showNavDoubleTapTooltipStateProvider,
    );
    final showUpdatesBadge = ref.watch(showUpdatesBadgeStateProvider);
    final autoUpdateInterval = ref.watch(
      autoLibraryUpdateIntervalStateProvider,
    );
    final autoUpdateWifiOnly = ref.watch(
      autoLibraryUpdateWifiOnlyStateProvider,
    );
    final doHState = ref.watch(doHProviderStateProvider);
    final availableProviders = ref.watch(availableDoHProvidersProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n!.general)),
      body: SingleChildScrollView(
        padding: pageInsets(context),
        child: Column(
          children: [
            ListTile(
              onTap: () => _showAutoLibraryUpdateDialog(
                context,
                ref,
                autoUpdateInterval,
              ),
              title: Text(l10n.auto_library_update),
              subtitle: Text(
                // When it's off, say what the setting does; the word "Never"
                // on its own doesn't explain what would otherwise happen.
                autoUpdateInterval == 0
                    ? l10n.auto_library_update_subtitle
                    : _autoLibraryUpdateLabel(context, autoUpdateInterval),
                style: TextStyle(fontSize: 11, color: context.secondaryColor),
              ),
            ),
            if (autoUpdateInterval > 0)
              SwitchListTile(
                value: autoUpdateWifiOnly,
                title: Text(l10n.auto_library_update_wifi_only),
                subtitle: Text(
                  l10n.auto_library_update_wifi_only_subtitle,
                  style: TextStyle(fontSize: 11, color: context.secondaryColor),
                ),
                onChanged: (value) => ref
                    .read(autoLibraryUpdateWifiOnlyStateProvider.notifier)
                    .set(value),
              ),
            ListTile(
              onTap: () => _showUpdateRestrictionsDialog(context, ref),
              title: Text(l10n.skip_in_library_updates),
              subtitle: Text(
                _updateRestrictionsLabel(context),
                style: TextStyle(fontSize: 11, color: context.secondaryColor),
              ),
            ),
            ListTile(
              onTap: () => _showCategoryUpdateDialog(context),
              title: Text(l10n.categories),
              subtitle: Text(
                _categoryUpdateSummary(context),
                style: TextStyle(fontSize: 11, color: context.secondaryColor),
              ),
            ),
            SwitchListTile(
              value: ref.watch(libraryUpdateRefreshMetadataProvider),
              title: Text(l10n.library_update_refresh_metadata),
              subtitle: Text(
                l10n.library_update_refresh_metadata_summary,
                style: TextStyle(fontSize: 11, color: context.secondaryColor),
              ),
              onChanged: (value) => ref
                  .read(libraryUpdateRefreshMetadataProvider.notifier)
                  .set(value),
            ),
            ExpansionTile(
              title: Text(l10n.dns_over_https),
              initiallyExpanded: doHState.enabled,
              trailing: IgnorePointer(
                child: Switch(value: doHState.enabled, onChanged: (_) {}),
              ),
              onExpansionChanged: (value) => ref
                  .read(doHProviderStateProvider.notifier)
                  .setDoHEnabled(value),
              children: [
                ListTile(
                  title: Text(l10n.dns_provider),
                  subtitle: Text(
                    doHState.providerId == DoHProviders.customId
                        ? (DohCustomStore.url.trim().isEmpty
                              ? l10n.custom
                              : '${l10n.custom} · ${DohCustomStore.url.trim()}')
                        : (DoHProviders.byId[doHState.providerId ?? 0]?.name ??
                              DoHProviders.cloudflare.name),
                    style: TextStyle(
                      fontSize: 11,
                      color: context.secondaryColor,
                    ),
                  ),
                  onTap: () {
                    // Default to Cloudflare (id 0) to match the subtitle, so the
                    // dialog doesn't preselect a different provider than shown.
                    final providerId = doHState.providerId ?? 0;
                    final rootContext = context;
                    showDialog(
                      context: context,
                      builder: (context) {
                        return AlertDialog(
                          title: Text(l10n.dns_provider),
                          content: SizedBox(
                            width: context.width(0.8),
                            child: RadioGroup(
                              groupValue: providerId,
                              onChanged: (value) {
                                Navigator.pop(context);
                                if (value == DoHProviders.customId) {
                                  _showCustomDohDialog(
                                    rootContext,
                                    ref,
                                    DohCustomStore.url,
                                  );
                                } else {
                                  ref
                                      .read(doHProviderStateProvider.notifier)
                                      .setDoHProvider(value!);
                                }
                              },
                              child: SuperListView.builder(
                                shrinkWrap: true,
                                itemCount: availableProviders.length + 1,
                                itemBuilder: (context, index) {
                                  // Last row: the user-supplied custom endpoint.
                                  if (index == availableProviders.length) {
                                    return RadioListTile(
                                      dense: true,
                                      contentPadding: const EdgeInsets.all(0),
                                      value: DoHProviders.customId,
                                      title: Text(context.l10n.custom),
                                    );
                                  }
                                  final provider = availableProviders[index];
                                  return RadioListTile(
                                    dense: true,
                                    contentPadding: const EdgeInsets.all(0),
                                    value: provider.id,
                                    title: Text(provider.name),
                                  );
                                },
                              ),
                            ),
                          ),
                          actions: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton(
                                  onPressed: () async {
                                    Navigator.pop(context);
                                  },
                                  child: Text(
                                    l10n.cancel,
                                    style: TextStyle(
                                      color: context.primaryColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ],
            ),
            if (!doHState.enabled)
              ListTile(
                onTap: () => _showCustomDnsDialog(context, ref, customDns),
                title: Text(l10n.custom_dns),
                subtitle: Text(
                  customDns,
                  style: TextStyle(fontSize: 11, color: context.secondaryColor),
                ),
              ),
            ListTile(
              onTap: () => _showDefaultUserAgentDialog(context, ref, userAgent),
              title: Text(context.l10n.default_user_agent),
              subtitle: Text(
                userAgent,
                style: TextStyle(fontSize: 11, color: context.secondaryColor),
              ),
            ),
            // A way back to the first-run screen. It is the only way to see it
            // once it has been dismissed, and on a debug build, where a fresh
            // install skips it, the only way to see it at all.
            ListTile(
              onTap: () => ref
                  .read(onboardingCompletedStateProvider.notifier)
                  .showAgain(),
              title: Text(context.l10n.onboarding_replay),
              subtitle: Text(
                context.l10n.onboarding_replay_subtitle,
                style: TextStyle(fontSize: 11, color: context.secondaryColor),
              ),
            ),
            ListTile(
              onTap: () => _showCfProxyDialog(context),
              title: Text(context.l10n.cloudflare_bypass_proxy),
              subtitle: Text(
                CfProxyStore.url.isEmpty
                    ? 'Optional FlareSolverr / Byparr URL'
                    : CfProxyStore.url,
                style: TextStyle(fontSize: 11, color: context.secondaryColor),
              ),
            ),
            Container(
              margin: const EdgeInsets.all(20.0),
              padding: const EdgeInsets.all(10.0),
              decoration: BoxDecoration(
                border: Border.all(width: 3.0, color: context.primaryColor),
                borderRadius: BorderRadius.all(Radius.circular(5.0)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Text(
                        context.l10n.recommendations_weights,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(width: 20),
                      OutlinedButton.icon(
                        onPressed: () {
                          final defaultWeights = AlgorithmWeights();
                          setState(() {
                            _genre = defaultWeights.genre!;
                            _setting = defaultWeights.setting!;
                            _synopsis = defaultWeights.synopsis!;
                            _theme = defaultWeights.theme!;
                          });
                          ref
                              .read(algorithmWeightsStateProvider.notifier)
                              .set(defaultWeights);
                        },
                        label: Text(context.l10n.reset),
                        icon: const Icon(Icons.restore),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: EdgeInsets.all(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context.l10n.recommendations_weights_genre),
                        Text(
                          (_genre / 100).toStringAsFixed(2),
                          style: TextStyle(
                            fontSize: 11,
                            color: context.secondaryColor,
                          ),
                        ),
                        const SizedBox(height: 20),
                        TvEscapableSlider(
                          enabled: isTv,
                          onDecrease: () {
                            setState(() => _genre = (_genre - 1).clamp(0, 100));
                            ref
                                .read(algorithmWeightsStateProvider.notifier)
                                .setWeights(genre: _genre);
                          },
                          onIncrease: () {
                            setState(() => _genre = (_genre + 1).clamp(0, 100));
                            ref
                                .read(algorithmWeightsStateProvider.notifier)
                                .setWeights(genre: _genre);
                          },
                          child: SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              overlayShape: const RoundSliderOverlayShape(
                                overlayRadius: 5.0,
                              ),
                            ),
                            child: Slider.adaptive(
                              min: 0,
                              max: 100,
                              value: _genre.toDouble(),
                              onChanged: (value) {
                                HapticFeedback.vibrate();
                                setState(() {
                                  _genre = value.toInt();
                                });
                              },
                              onChangeEnd: (value) => ref
                                  .read(algorithmWeightsStateProvider.notifier)
                                  .setWeights(genre: _genre),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: EdgeInsets.all(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context.l10n.recommendations_weights_setting),
                        Text(
                          (_setting / 100).toStringAsFixed(2),
                          style: TextStyle(
                            fontSize: 11,
                            color: context.secondaryColor,
                          ),
                        ),
                        const SizedBox(height: 20),
                        TvEscapableSlider(
                          enabled: isTv,
                          onDecrease: () {
                            setState(
                              () => _setting = (_setting - 1).clamp(0, 100),
                            );
                            ref
                                .read(algorithmWeightsStateProvider.notifier)
                                .setWeights(setting: _setting);
                          },
                          onIncrease: () {
                            setState(
                              () => _setting = (_setting + 1).clamp(0, 100),
                            );
                            ref
                                .read(algorithmWeightsStateProvider.notifier)
                                .setWeights(setting: _setting);
                          },
                          child: SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              overlayShape: const RoundSliderOverlayShape(
                                overlayRadius: 5.0,
                              ),
                            ),
                            child: Slider.adaptive(
                              min: 0,
                              max: 100,
                              value: _setting.toDouble(),
                              onChanged: (value) {
                                HapticFeedback.vibrate();
                                setState(() {
                                  _setting = value.toInt();
                                });
                              },
                              onChangeEnd: (value) => ref
                                  .read(algorithmWeightsStateProvider.notifier)
                                  .setWeights(setting: _setting),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: EdgeInsets.all(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context.l10n.recommendations_weights_synopsis),
                        Text(
                          (_synopsis / 100).toStringAsFixed(2),
                          style: TextStyle(
                            fontSize: 11,
                            color: context.secondaryColor,
                          ),
                        ),
                        const SizedBox(height: 20),
                        TvEscapableSlider(
                          enabled: isTv,
                          onDecrease: () {
                            setState(
                              () => _synopsis = (_synopsis - 1).clamp(0, 100),
                            );
                            ref
                                .read(algorithmWeightsStateProvider.notifier)
                                .setWeights(synopsis: _synopsis);
                          },
                          onIncrease: () {
                            setState(
                              () => _synopsis = (_synopsis + 1).clamp(0, 100),
                            );
                            ref
                                .read(algorithmWeightsStateProvider.notifier)
                                .setWeights(synopsis: _synopsis);
                          },
                          child: SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              overlayShape: const RoundSliderOverlayShape(
                                overlayRadius: 5.0,
                              ),
                            ),
                            child: Slider.adaptive(
                              min: 0,
                              max: 100,
                              value: _synopsis.toDouble(),
                              onChanged: (value) {
                                HapticFeedback.vibrate();
                                setState(() {
                                  _synopsis = value.toInt();
                                });
                              },
                              onChangeEnd: (value) => ref
                                  .read(algorithmWeightsStateProvider.notifier)
                                  .setWeights(synopsis: _synopsis),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: EdgeInsets.all(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context.l10n.recommendations_weights_theme),
                        Text(
                          (_theme / 100).toStringAsFixed(2),
                          style: TextStyle(
                            fontSize: 11,
                            color: context.secondaryColor,
                          ),
                        ),
                        const SizedBox(height: 20),
                        TvEscapableSlider(
                          enabled: isTv,
                          onDecrease: () {
                            setState(() => _theme = (_theme - 1).clamp(0, 100));
                            ref
                                .read(algorithmWeightsStateProvider.notifier)
                                .setWeights(theme: _theme);
                          },
                          onIncrease: () {
                            setState(() => _theme = (_theme + 1).clamp(0, 100));
                            ref
                                .read(algorithmWeightsStateProvider.notifier)
                                .setWeights(theme: _theme);
                          },
                          child: SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              overlayShape: const RoundSliderOverlayShape(
                                overlayRadius: 5.0,
                              ),
                            ),
                            child: Slider.adaptive(
                              min: 0,
                              max: 100,
                              value: _theme.toDouble(),
                              onChanged: (value) {
                                HapticFeedback.vibrate();
                                setState(() {
                                  _theme = value.toInt();
                                });
                              },
                              onChangeEnd: (value) => ref
                                  .read(algorithmWeightsStateProvider.notifier)
                                  .setWeights(theme: _theme),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SwitchListTile(
              value: ref.watch(memoryOverlayVisibleProvider),
              title: Text(l10n.memory_overlay),
              subtitle: Text(l10n.memory_overlay_subtitle),
              onChanged: (value) =>
                  ref.read(memoryOverlayVisibleProvider.notifier).set(value),
            ),
            // Linux only: url_launcher can only reach the OS default handler,
            // so this is the one platform where a named browser is possible.
            if (Platform.isLinux)
              ListTile(
                title: Text(context.l10n.open_external_links_with),
                subtitle: Text(_externalBrowserLabel(context)),
                onTap: _pickExternalBrowser,
              ),
            SwitchListTile(
              value: showNavDoubleTapTooltip,
              title: Text(l10n.show_nav_double_tap_tooltip),
              subtitle: Text(l10n.show_nav_double_tap_tooltip_subtitle),
              onChanged: (value) => ref
                  .read(showNavDoubleTapTooltipStateProvider.notifier)
                  .set(value),
            ),
            SwitchListTile(
              value: showUpdatesBadge,
              title: Text(l10n.new_chapters_on_updates_icon),
              subtitle: Text(l10n.new_chapters_on_updates_icon_info),
              onChanged: (value) =>
                  ref.read(showUpdatesBadgeStateProvider.notifier).set(value),
            ),
            SwitchListTile(
              value: enableDiscordRpc,
              title: Text(l10n.enable_discord_rpc),
              onChanged: (value) {
                ref.read(enableDiscordRpcStateProvider.notifier).set(value);
                if (value) {
                  discordRpc?.connect(ref);
                } else {
                  discordRpc?.disconnect();
                }
              },
            ),
            SwitchListTile(
              value: hideDiscordRpcInIncognito,
              title: Text(l10n.hide_discord_rpc_incognito),
              onChanged: (value) {
                ref
                    .read(hideDiscordRpcInIncognitoStateProvider.notifier)
                    .set(value);
              },
            ),
            SwitchListTile(
              value: rpcShowReadingWatchingProgress,
              title: Text(l10n.rpc_show_reading_watching_progress),
              onChanged: (value) {
                ref
                    .read(rpcShowReadingWatchingProgressStateProvider.notifier)
                    .set(value);
              },
            ),
            SwitchListTile(
              value: rpcShowTitleState,
              title: Text(l10n.rpc_show_title),
              onChanged: (value) {
                ref.read(rpcShowTitleStateProvider.notifier).set(value);
              },
            ),
            SwitchListTile(
              value: rpcShowCoverImage,
              title: Text(l10n.rpc_show_cover_image),
              onChanged: (value) {
                ref.read(rpcShowCoverImageStateProvider.notifier).set(value);
              },
            ),
          ],
        ),
      ),
    );
  }

  /// The saved browser's name, or "System default" when none is chosen.
  String _externalBrowserLabel(BuildContext context) {
    final l10n = context.l10n;
    final browsers = ExternalBrowser.available();
    if (browsers.isEmpty) return l10n.no_browsers_detected;
    final id = ExternalBrowser.savedId;
    if (id.isEmpty) return l10n.system_default;
    for (final browser in browsers) {
      if (browser.id == id) return browser.name;
    }
    return l10n.system_default;
  }

  Future<void> _pickExternalBrowser() async {
    final browsers = ExternalBrowser.available();
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.open_external_links_with),
        content: SizedBox(
          width: context.width(0.8),
          child: RadioGroup<String>(
            groupValue: ExternalBrowser.savedId,
            onChanged: (id) {
              if (id == null) return;
              ExternalBrowser.save(id);
              Navigator.pop(context);
              setState(() {});
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RadioListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  value: '',
                  title: Text(context.l10n.system_default),
                ),
                for (final browser in browsers)
                  RadioListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: browser.id,
                    title: Text(browser.name),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The label for one of [libraryUpdateIntervals], in hours.
  String _autoLibraryUpdateLabel(BuildContext context, int hours) {
    final l10n = context.l10n;
    return switch (hours) {
      12 => l10n.auto_library_update_12_hours,
      24 => l10n.auto_library_update_daily,
      48 => l10n.auto_library_update_2_days,
      168 => l10n.auto_library_update_weekly,
      _ => l10n.auto_library_update_never,
    };
  }

  String _updateRestrictionsLabel(BuildContext context) {
    final l10n = l10nLocalizations(context)!;
    final picked = ref.watch(libraryUpdateRestrictionsProvider);
    final labels = [
      if (picked.completed) l10n.completed,
      if (picked.unread) l10n.unread,
      if (picked.notStarted) l10n.not_started,
    ];
    return labels.isEmpty ? l10n.none : labels.join(', ');
  }

  /// The three restrictions library updates honour, picked together.
  Future<void> _showUpdateRestrictionsDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final l10n = l10nLocalizations(context)!;
    var value = ref.read(libraryUpdateRestrictionsProvider);
    LibraryUpdateRestrictions update(
      bool? completed,
      bool? unread,
      bool? notStarted,
    ) => LibraryUpdateRestrictions(
      completed: completed ?? value.completed,
      unread: unread ?? value.unread,
      notStarted: notStarted ?? value.notStarted,
    );
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(l10n.skip_in_library_updates),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CheckboxListTile(
                value: value.completed,
                title: Text(l10n.completed),
                onChanged: (v) =>
                    setDialogState(() => value = update(v, null, null)),
              ),
              CheckboxListTile(
                value: value.unread,
                title: Text(l10n.unread),
                onChanged: (v) =>
                    setDialogState(() => value = update(null, v, null)),
              ),
              CheckboxListTile(
                value: value.notStarted,
                title: Text(l10n.not_started),
                onChanged: (v) =>
                    setDialogState(() => value = update(null, null, v)),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l10n.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(l10n.ok),
            ),
          ],
        ),
      ),
    );
    if (accepted != true) return;
    ref.read(libraryUpdateRestrictionsProvider.notifier).set(value);
  }

  List<Category> _sortedCategories() {
    return [...categoryRepository.getAll()]..sort((a, b) {
      final type = a.forItemType.index.compareTo(b.forItemType.index);
      if (type != 0) return type;
      final pos = (a.pos ?? 0).compareTo(b.pos ?? 0);
      if (pos != 0) return pos;
      return (a.name ?? '').compareTo(b.name ?? '');
    });
  }

  String _categoryUpdateSummary(BuildContext context) {
    final l10n = l10nLocalizations(context)!;
    final includedIds = ref.watch(libraryUpdateCategoriesProvider);
    final categories = _sortedCategories();
    final includedNames = [
      for (final category in categories)
        if (includedIds.contains(category.id)) category.name ?? '',
    ];
    final excludedNames = [
      for (final category in categories)
        if (category.shouldUpdate == false) category.name ?? '',
    ];
    final includeLabel = includedNames.isEmpty
        ? l10n.all
        : includedNames.join(', ');
    final excludeLabel = excludedNames.isEmpty
        ? l10n.none
        : excludedNames.join(', ');
    return '${l10n.include}: $includeLabel\n${l10n.exclude}: $excludeLabel';
  }

  Future<void> _showCategoryUpdateDialog(BuildContext context) async {
    final l10n = l10nLocalizations(context)!;
    final categories = _sortedCategories();
    final includedIds = ref.read(libraryUpdateCategoriesProvider);
    final states = <int, _CategoryUpdateState>{
      for (final category in categories)
        category.id!: category.shouldUpdate == false
            ? _CategoryUpdateState.excluded
            : includedIds.contains(category.id)
            ? _CategoryUpdateState.included
            : _CategoryUpdateState.neutral,
    };
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(l10n.categories),
          content: SizedBox(
            width: dialogContext.width(0.8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.library_update_categories_details),
                if (categories.isNotEmpty)
                  SizedBox(
                    height: dialogContext.height(0.4),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: categories.length,
                      itemBuilder: (context, index) {
                        final category = categories[index];
                        final state =
                            states[category.id!] ??
                            _CategoryUpdateState.neutral;
                        final primary = Theme.of(context).colorScheme.primary;
                        final (icon, label, color) = switch (state) {
                          _CategoryUpdateState.neutral => (
                            Icons.check_box_outline_blank,
                            l10n.not_selected,
                            null,
                          ),
                          _CategoryUpdateState.included => (
                            Icons.check_box,
                            l10n.selected,
                            primary,
                          ),
                          _CategoryUpdateState.excluded => (
                            Icons.disabled_by_default_outlined,
                            l10n.excluded,
                            primary,
                          ),
                        };
                        return ListTile(
                          title: Text(category.name ?? ''),
                          trailing: Tooltip(
                            message: label,
                            child: Icon(
                              icon,
                              color: color,
                              semanticLabel: label,
                            ),
                          ),
                          onTap: () => setDialogState(() {
                            states[category.id!] = switch (state) {
                              _CategoryUpdateState.neutral =>
                                _CategoryUpdateState.included,
                              _CategoryUpdateState.included =>
                                _CategoryUpdateState.excluded,
                              _CategoryUpdateState.excluded =>
                                _CategoryUpdateState.neutral,
                            };
                          }),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l10n.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(l10n.ok),
            ),
          ],
        ),
      ),
    );
    if (accepted != true) return;
    final included = <int>[];
    for (final category in categories) {
      final state = states[category.id!] ?? _CategoryUpdateState.neutral;
      final excluded = state == _CategoryUpdateState.excluded;
      if (state == _CategoryUpdateState.included) {
        included.add(category.id!);
      }
      final wasExcluded = category.shouldUpdate == false;
      if (wasExcluded != excluded) {
        category.shouldUpdate = !excluded;
        await categoryRepository.save(category);
      }
    }
    ref.read(libraryUpdateCategoriesProvider.notifier).set(included);
    if (mounted) setState(() {});
  }

  void _showAutoLibraryUpdateDialog(
    BuildContext context,
    WidgetRef ref,
    int current,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.l10n.auto_library_update),
        content: SizedBox(
          width: context.width(0.8),
          child: RadioGroup(
            groupValue: current,
            onChanged: (value) {
              Navigator.pop(context);
              if (value == null) return;
              ref
                  .read(autoLibraryUpdateIntervalStateProvider.notifier)
                  .set(value);
            },
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final hours in libraryUpdateIntervals)
                  RadioListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: hours,
                    title: Text(_autoLibraryUpdateLabel(context, hours)),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.l10n.cancel),
          ),
        ],
      ),
    );
  }

  void _showCustomDohDialog(
    BuildContext context,
    WidgetRef ref,
    String customDohUrl,
  ) {
    final controller = TextEditingController(text: customDohUrl);
    String url = customDohUrl;
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          final parsed = Uri.tryParse(url.trim());
          final isValid =
              parsed != null &&
              parsed.scheme == 'https' &&
              parsed.host.isNotEmpty;
          return AlertDialog(
            title: Text(
              context.l10n.custom_doh_url,
              style: const TextStyle(fontSize: 24),
            ),
            content: SizedBox(
              width: context.width(0.8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: TextFormField(
                      controller: controller,
                      autofocus: true,
                      keyboardType: TextInputType.url,
                      onChanged: (value) => setState(() => url = value),
                      decoration: outlinedFieldDecoration(
                        hintText: 'https://example.com/dns-query',
                        helperText: context.l10n.custom_doh_url_helper,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: context.width(1),
                    child: ElevatedButton(
                      onPressed: isValid
                          ? () {
                              ref
                                  .read(doHProviderStateProvider.notifier)
                                  .setCustomDoH(url.trim());
                              Navigator.pop(context);
                            }
                          : null,
                      child: Text(context.l10n.dialog_confirm),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showCfProxyDialog(BuildContext context) {
    final controller = TextEditingController(text: CfProxyStore.url);
    String url = CfProxyStore.url;
    showDialog(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setLocalState) {
          final trimmed = url.trim();
          final isValid =
              trimmed.isEmpty ||
              trimmed.startsWith('http://') ||
              trimmed.startsWith('https://');
          return AlertDialog(
            title: Text(
              context.l10n.cloudflare_bypass_proxy,
              style: TextStyle(fontSize: 24),
            ),
            content: SizedBox(
              width: context.width(0.8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: TextFormField(
                      controller: controller,
                      autofocus: true,
                      keyboardType: TextInputType.url,
                      onChanged: (value) => setLocalState(() => url = value),
                      decoration: outlinedFieldDecoration(
                        hintText: 'http://localhost:8191/v1',
                        helperText:
                            'FlareSolverr / Byparr endpoint. Leave empty to '
                            'disable.',
                        helperMaxLines: 2,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: context.width(1),
                    child: ElevatedButton(
                      onPressed: isValid
                          ? () {
                              CfProxyStore.setUrl(trimmed);
                              Navigator.pop(dialogContext);
                              if (mounted) setState(() {});
                            }
                          : null,
                      child: Text(context.l10n.dialog_confirm),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showCustomDnsDialog(
    BuildContext context,
    WidgetRef ref,
    String customDns,
  ) {
    final dnsController = TextEditingController(text: customDns);
    String dns = customDns;
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          return AlertDialog(
            title: Text(
              context.l10n.custom_dns,
              style: const TextStyle(fontSize: 30),
            ),
            content: SizedBox(
              width: context.width(0.8),
              height: context.height(0.3),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: TextFormField(
                      controller: dnsController,
                      autofocus: true,
                      onChanged: (value) => setState(() {
                        dns = value;
                      }),
                      decoration: outlinedFieldDecoration(hintText: "8.8.8.8"),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: SizedBox(
                      width: context.width(1),
                      child: ElevatedButton(
                        onPressed: () {
                          ref.read(customDnsStateProvider.notifier).set(dns);
                          Navigator.pop(context);
                        },
                        child: Text(context.l10n.dialog_confirm),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

void _showDefaultUserAgentDialog(
  BuildContext context,
  WidgetRef ref,
  String ua,
) {
  final uaController = TextEditingController(text: ua);
  showDialog(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) {
        return AlertDialog(
          title: Text(
            context.l10n.default_user_agent,
            style: const TextStyle(fontSize: 30),
          ),
          content: SizedBox(
            width: context.width(0.8),
            height: context.height(0.3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: TextFormField(
                    controller: uaController,
                    autofocus: true,

                    decoration: outlinedFieldDecoration(
                      hintText: "Mozilla/5.0 (Windows NT 10.0; Win64; x64)...",
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: SizedBox(
                    width: context.width(1),
                    child: ElevatedButton(
                      onPressed: () async {
                        ref
                            .watch(userAgentStateProvider.notifier)
                            .set(uaController.text);
                        if (!context.mounted) return;
                        Navigator.pop(context);
                      },
                      child: Text(context.l10n.dialog_confirm),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
