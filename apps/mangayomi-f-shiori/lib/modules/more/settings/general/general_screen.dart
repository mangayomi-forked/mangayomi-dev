import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:shiori/shiori.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi_core/utils/discord_rpc.dart';
import 'package:mangayomi_core/services/external_browser.dart';
import 'package:mangayomi_core/modules/more/settings/general/providers/memory_probe_provider.dart';
import 'package:mangayomi_core/models/category.dart';
import 'package:mangayomi_core/models/settings.dart';
import 'package:mangayomi_core/modules/more/providers/algorithm_weights_state_provider.dart';
import 'package:mangayomi_core/modules/more/settings/browse/providers/browse_state_provider.dart';
import 'package:mangayomi_core/modules/more/settings/general/providers/general_state_provider.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi_core/providers/library_update_categories_provider.dart';
import 'package:mangayomi_core/repositories/category_repository.dart';
import 'package:mangayomi_core/modules/more/settings/general/providers/doh_provider_notifier.dart';
import 'package:mangayomi_core/services/http/doh/doh_custom_store.dart';
import 'package:mangayomi_core/services/http/cf_proxy_store.dart';
import 'package:mangayomi_core/services/library_updater.dart';
import 'package:mangayomi_core/services/http/doh/doh_providers.dart';
import 'package:mangayomi_core/utils/platform_utils.dart';
import 'package:mangayomi_core/modules/onboarding/providers/onboarding_state_provider.dart';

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
    final l10n = context.l10n;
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
    final autoUpdateInterval = ref.watch(
      autoLibraryUpdateIntervalStateProvider,
    );
    final autoUpdateWifiOnly = ref.watch(
      autoLibraryUpdateWifiOnlyStateProvider,
    );
    final refreshMetadata = ref.watch(libraryUpdateRefreshMetadataProvider);
    final doHState = ref.watch(doHProviderStateProvider);
    final availableProviders = ref.watch(availableDoHProvidersProvider);
    final weights = [
      (l10n.recommendations_weights_genre, _genre, (int v) => _genre = v),
      (l10n.recommendations_weights_setting, _setting, (int v) => _setting = v),
      (
        l10n.recommendations_weights_synopsis,
        _synopsis,
        (int v) => _synopsis = v,
      ),
      (l10n.recommendations_weights_theme, _theme, (int v) => _theme = v),
    ];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.general)),
      body: ListView(
        padding: pageInsets(context),
        children: [
          ShioriSettingsGroup(
            title: l10n.library,
            children: [
              ShioriValueRow<int>(
                autofocus: isTv,
                title: l10n.auto_library_update,
                value: autoUpdateInterval,
                // When it's off, say what the setting does; the word "Never"
                // on its own doesn't explain what would otherwise happen.
                description: autoUpdateInterval == 0
                    ? l10n.auto_library_update_subtitle
                    : null,
                options: [
                  for (final hours in libraryUpdateIntervals)
                    ShioriChoice(
                      hours,
                      _autoLibraryUpdateLabel(context, hours),
                    ),
                ],
                onChanged: (v) => ref
                    .read(autoLibraryUpdateIntervalStateProvider.notifier)
                    .set(v),
              ),
              if (autoUpdateInterval > 0)
                ShioriSwitchRow(
                  title: l10n.auto_library_update_wifi_only,
                  subtitle: l10n.auto_library_update_wifi_only_subtitle,
                  value: autoUpdateWifiOnly,
                  onChanged: (v) => ref
                      .read(autoLibraryUpdateWifiOnlyStateProvider.notifier)
                      .set(v),
                ),
              ShioriSwitchRow(
                title: l10n.library_update_refresh_metadata,
                subtitle: l10n.library_update_refresh_metadata_summary,
                value: refreshMetadata,
                onChanged: (v) => ref
                    .read(libraryUpdateRefreshMetadataProvider.notifier)
                    .set(v),
              ),
              _UpdateRestrictionsRow(),
              const _LibraryUpdateCategoriesRow(),
            ],
          ),
          ShioriSettingsGroup(
            title: l10n.group_network,
            children: [
              ShioriSwitchRow(
                title: l10n.dns_over_https,
                value: doHState.enabled,
                onChanged: (v) => ref
                    .read(doHProviderStateProvider.notifier)
                    .setDoHEnabled(v),
              ),
              if (doHState.enabled)
                ShioriSettingRow(
                  title: l10n.dns_provider,
                  subtitle: doHState.providerId == DoHProviders.customId
                      ? (DohCustomStore.url.trim().isEmpty
                            ? l10n.custom
                            : '${l10n.custom} · ${DohCustomStore.url.trim()}')
                      : (DoHProviders.byId[doHState.providerId ?? 0]?.name ??
                            DoHProviders.cloudflare.name),
                  onTap: () => _pickDohProvider(
                    // Cloudflare (id 0) when unset, to match the subtitle.
                    doHState.providerId ?? 0,
                    availableProviders,
                  ),
                )
              else
                ShioriSettingRow(
                  title: l10n.custom_dns_title,
                  // Blank uses the system's, as the title used to explain.
                  subtitle: customDns.isEmpty
                      ? l10n.custom_dns_system
                      : customDns,
                  onTap: () => _editCustomDns(customDns),
                ),
              ShioriSettingRow(
                title: l10n.default_user_agent,
                subtitle: userAgent,
                onTap: () => _editUserAgent(userAgent),
              ),
              ShioriSettingRow(
                title: l10n.cloudflare_bypass_proxy,
                subtitle: CfProxyStore.url.isEmpty
                    ? l10n.cloudflare_bypass_proxy_hint
                    : CfProxyStore.url,
                onTap: _editCfProxy,
              ),
            ],
          ),
          ShioriSettingsGroup(
            title: l10n.recommendations_weights,
            children: [
              for (final (title, value, assign) in weights)
                ShioriSliderRow(
                  title: title,
                  value: value.toDouble(),
                  min: 0,
                  max: 100,
                  divisions: 100,
                  valueLabel: (v) => (v / 100).toStringAsFixed(2),
                  onChanged: (v) => setState(() => assign(v.round())),
                  onChangeEnd: (_) => ref
                      .read(algorithmWeightsStateProvider.notifier)
                      .setWeights(
                        genre: _genre,
                        setting: _setting,
                        synopsis: _synopsis,
                        theme: _theme,
                      ),
                ),
              ShioriSettingRow(
                icon: Symbols.restore_rounded,
                title: l10n.reset,
                onTap: () {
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
              ),
            ],
          ),
          ShioriSettingsGroup(
            title: l10n.group_discord,
            children: [
              ShioriSwitchRow(
                title: l10n.enable_discord_rpc,
                value: enableDiscordRpc,
                onChanged: (value) {
                  ref.read(enableDiscordRpcStateProvider.notifier).set(value);
                  if (value) {
                    discordRpc?.connect(ref);
                  } else {
                    discordRpc?.disconnect();
                  }
                },
              ),
              if (enableDiscordRpc) ...[
                ShioriSwitchRow(
                  title: l10n.hide_discord_rpc_incognito,
                  value: hideDiscordRpcInIncognito,
                  onChanged: (v) => ref
                      .read(hideDiscordRpcInIncognitoStateProvider.notifier)
                      .set(v),
                ),
                ShioriSwitchRow(
                  title: l10n.rpc_show_reading_watching_progress,
                  value: rpcShowReadingWatchingProgress,
                  onChanged: (v) => ref
                      .read(
                        rpcShowReadingWatchingProgressStateProvider.notifier,
                      )
                      .set(v),
                ),
                ShioriSwitchRow(
                  title: l10n.rpc_show_title,
                  value: rpcShowTitleState,
                  onChanged: (v) =>
                      ref.read(rpcShowTitleStateProvider.notifier).set(v),
                ),
                ShioriSwitchRow(
                  title: l10n.rpc_show_cover_image,
                  value: rpcShowCoverImage,
                  onChanged: (v) =>
                      ref.read(rpcShowCoverImageStateProvider.notifier).set(v),
                ),
              ],
            ],
          ),
          ShioriSettingsGroup(
            title: l10n.other,
            children: [
              // Linux only: url_launcher can only reach the OS default handler,
              // so this is the one platform where a named browser is possible.
              // Re-scan on open so a browser installed since the last visit
              // shows up in the list.
              if (Platform.isLinux)
                ShioriValueRow<String>(
                  title: l10n.external_browser,
                  value: ExternalBrowser.savedId,
                  description: ExternalBrowser.available().isEmpty
                      ? l10n.no_browsers_detected
                      : null,
                  options: [
                    ShioriChoice('', l10n.system_default),
                    for (final browser in ExternalBrowser.available())
                      ShioriChoice(browser.id, browser.name),
                  ],
                  onChanged: (id) {
                    ExternalBrowser.save(id);
                    setState(() {});
                  },
                ),
              ShioriSwitchRow(
                title: l10n.show_nav_double_tap_tooltip,
                subtitle: l10n.show_nav_double_tap_tooltip_subtitle,
                value: showNavDoubleTapTooltip,
                onChanged: (v) => ref
                    .read(showNavDoubleTapTooltipStateProvider.notifier)
                    .set(v),
              ),
              ShioriSwitchRow(
                title: l10n.memory_overlay,
                subtitle: l10n.memory_overlay_subtitle,
                value: ref.watch(memoryOverlayVisibleProvider),
                onChanged: (v) =>
                    ref.read(memoryOverlayVisibleProvider.notifier).set(v),
              ),
              // A way back to the first-run screen. It is the only way to see
              // it once it has been dismissed, and on a debug build, where a
              // fresh install skips it, the only way to see it at all.
              ShioriSettingRow(
                title: l10n.onboarding_replay,
                subtitle: l10n.onboarding_replay_subtitle,
                onTap: () => ref
                    .read(onboardingCompletedStateProvider.notifier)
                    .showAgain(),
              ),
            ],
          ),
        ],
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

  /// The resolvers, then a custom endpoint, which asks for its URL.
  Future<void> _pickDohProvider(
    int current,
    List<DoHProvider> providers,
  ) async {
    final picked = await showShioriChoice<int>(
      context,
      title: context.l10n.dns_provider,
      selected: current,
      options: [
        for (final provider in providers)
          ShioriChoice(provider.id, provider.name),
        ShioriChoice(DoHProviders.customId, context.l10n.custom),
      ],
    );
    if (picked == null || !mounted) return;
    if (picked == DoHProviders.customId) {
      final url = await showShioriPrompt(
        context,
        title: context.l10n.custom_doh_url,
        message: context.l10n.custom_doh_url_helper,
        confirmLabel: context.l10n.dialog_confirm,
        initialValue: DohCustomStore.url,
        hint: 'https://example.com/dns-query',
        keyboardType: TextInputType.url,
        validator: (text) {
          final parsed = Uri.tryParse(text.trim());
          return parsed != null &&
                  parsed.scheme == 'https' &&
                  parsed.host.isNotEmpty
              ? null
              : context.l10n.invalid_url('https://');
        },
      );
      if (url == null) return;
      ref.read(doHProviderStateProvider.notifier).setCustomDoH(url.trim());
    } else {
      ref.read(doHProviderStateProvider.notifier).setDoHProvider(picked);
    }
  }

  Future<void> _editCfProxy() async {
    final url = await showShioriPrompt(
      context,
      title: context.l10n.cloudflare_bypass_proxy,
      message: context.l10n.cloudflare_bypass_proxy_message,
      confirmLabel: context.l10n.dialog_confirm,
      initialValue: CfProxyStore.url,
      hint: 'http://localhost:8191/v1',
      keyboardType: TextInputType.url,
      allowEmpty: true,
      validator: (text) {
        final t = text.trim();
        return t.isEmpty || t.startsWith('http://') || t.startsWith('https://')
            ? null
            : context.l10n.invalid_url('http(s)://');
      },
    );
    if (url == null) return;
    CfProxyStore.setUrl(url.trim());
    if (mounted) setState(() {});
  }

  Future<void> _editCustomDns(String current) async {
    final dns = await showShioriPrompt(
      context,
      title: context.l10n.custom_dns_title,
      confirmLabel: context.l10n.dialog_confirm,
      initialValue: current,
      hint: '8.8.8.8',
      allowEmpty: true,
    );
    if (dns != null) ref.read(customDnsStateProvider.notifier).set(dns);
  }

  Future<void> _editUserAgent(String current) async {
    final ua = await showShioriPrompt(
      context,
      title: context.l10n.default_user_agent,
      confirmLabel: context.l10n.dialog_confirm,
      initialValue: current,
      hint: 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)...',
      maxLines: 3,
    );
    if (ua != null) ref.read(userAgentStateProvider.notifier).set(ua);
  }
}

enum _UpdateRestriction { completed, unread, notStarted }

/// The entries every library update leaves alone, picked in one sheet.
class _UpdateRestrictionsRow extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final values = {
      _UpdateRestriction.completed: ref.watch(
        libraryUpdateSkipCompletedStateProvider,
      ),
      _UpdateRestriction.unread: ref.watch(
        libraryUpdateSkipUnreadStateProvider,
      ),
      _UpdateRestriction.notStarted: ref.watch(
        libraryUpdateSkipNotStartedStateProvider,
      ),
    };
    String label(_UpdateRestriction r) => switch (r) {
      _UpdateRestriction.completed => l10n.library_update_skip_completed,
      _UpdateRestriction.unread => l10n.library_update_skip_unread,
      _UpdateRestriction.notStarted => l10n.library_update_skip_not_started,
    };
    final selected = {
      for (final MapEntry(:key, :value) in values.entries)
        if (value) key,
    };
    return ShioriSettingRow(
      title: l10n.library_update_restrictions,
      subtitle: selected.isEmpty
          ? l10n.library_update_restrictions_none
          : selected.map(label).join(', '),
      onTap: () async {
        final picked = await showShioriMultiChoice<_UpdateRestriction>(
          context,
          title: l10n.library_update_restrictions,
          message: l10n.library_update_restrictions_subtitle,
          selected: selected,
          options: [
            for (final r in _UpdateRestriction.values)
              ShioriChoice(r, label(r)),
          ],
        );
        if (picked == null) return;
        ref
            .read(libraryUpdateSkipCompletedStateProvider.notifier)
            .set(picked.contains(_UpdateRestriction.completed));
        ref
            .read(libraryUpdateSkipUnreadStateProvider.notifier)
            .set(picked.contains(_UpdateRestriction.unread));
        ref
            .read(libraryUpdateSkipNotStartedStateProvider.notifier)
            .set(picked.contains(_UpdateRestriction.notStarted));
      },
    );
  }
}

/// Sorts categories in the same order everywhere the update settings show
/// them: by item type, then by their position, then by name.
List<Category> _sortedCategories(List<Category> categories) {
  final sorted = [...categories];
  sorted.sort((a, b) {
    final byType = a.forItemType.index.compareTo(b.forItemType.index);
    if (byType != 0) return byType;
    final byPos = (a.pos ?? 0).compareTo(b.pos ?? 0);
    if (byPos != 0) return byPos;
    return (a.name ?? '').compareTo(b.name ?? '');
  });
  return sorted;
}

String _categoriesSummary(
  BuildContext context,
  List<Category> categories,
  List<int> includedIds,
) {
  final l10n = context.l10n;
  final included = [
    for (final category in categories)
      if (category.id != null && includedIds.contains(category.id))
        category.name ?? '',
  ];
  final excluded = [
    for (final category in categories)
      if (category.shouldUpdate == false) category.name ?? '',
  ];
  return '${l10n.include}: ${included.isEmpty ? l10n.all : included.join(', ')}'
      '\n'
      '${l10n.exclude}: ${excluded.isEmpty ? l10n.none : excluded.join(', ')}';
}

/// The categories a whole-library update includes or excludes.
class _LibraryUpdateCategoriesRow extends ConsumerWidget {
  const _LibraryUpdateCategoriesRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final includedIds = ref.watch(libraryUpdateCategoriesProvider);
    return StreamBuilder<List<Category>>(
      stream: categoryRepository.watchAll(),
      builder: (context, snapshot) {
        final categories = _sortedCategories(snapshot.data ?? const []);
        return ShioriSettingRow(
          title: l10n.categories,
          subtitle: _categoriesSummary(context, categories, includedIds),
          onTap: () => showDialog<void>(
            context: context,
            builder: (_) => _LibraryUpdateCategoriesDialog(
              categories: categories,
              includedIds: includedIds,
            ),
          ),
        );
      },
    );
  }
}

enum _CategoryState { neutral, included, excluded }

class _LibraryUpdateCategoriesDialog extends ConsumerStatefulWidget {
  const _LibraryUpdateCategoriesDialog({
    required this.categories,
    required this.includedIds,
  });

  final List<Category> categories;
  final List<int> includedIds;

  @override
  ConsumerState<_LibraryUpdateCategoriesDialog> createState() =>
      _LibraryUpdateCategoriesDialogState();
}

class _LibraryUpdateCategoriesDialogState
    extends ConsumerState<_LibraryUpdateCategoriesDialog> {
  final Map<int, _CategoryState> _states = {};
  final Set<int> _initiallyExcluded = {};

  @override
  void initState() {
    super.initState();
    for (final category in widget.categories) {
      final id = category.id;
      if (id == null) continue;
      final excluded = category.shouldUpdate == false;
      if (excluded) _initiallyExcluded.add(id);
      _states[id] = excluded
          ? _CategoryState.excluded
          : widget.includedIds.contains(id)
          ? _CategoryState.included
          : _CategoryState.neutral;
    }
  }

  _CategoryState _next(_CategoryState state) => switch (state) {
    _CategoryState.neutral => _CategoryState.included,
    _CategoryState.included => _CategoryState.excluded,
    _CategoryState.excluded => _CategoryState.neutral,
  };

  String _stateLabel(BuildContext context, _CategoryState state) =>
      switch (state) {
        _CategoryState.included => context.l10n.selected,
        _CategoryState.excluded => context.l10n.excluded,
        _CategoryState.neutral => context.l10n.not_selected,
      };

  Future<void> _save() async {
    final saves = <Future<void>>[];
    for (final category in widget.categories) {
      final id = category.id;
      if (id == null) continue;
      final excluded = _states[id] == _CategoryState.excluded;
      if (excluded != _initiallyExcluded.contains(id)) {
        category.shouldUpdate = !excluded;
        saves.add(categoryRepository.save(category));
      }
    }
    final includedIds = [
      for (final category in widget.categories)
        if (category.id != null &&
            _states[category.id] == _CategoryState.included)
          category.id!,
    ];
    ref.read(libraryUpdateCategoriesProvider.notifier).set(includedIds);
    await Future.wait(saves);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = context.shiori;
    final c = tokens.color;
    return ShioriDialog(
      title: l10n.categories,
      content: SizedBox(
        width: double.maxFinite,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.55,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.library_update_categories_details),
              const SizedBox(height: ShioriSpace.s8),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: widget.categories.length,
                  itemBuilder: (context, index) {
                    final category = widget.categories[index];
                    final id = category.id;
                    if (id == null) return const SizedBox.shrink();
                    final state = _states[id] ?? _CategoryState.neutral;
                    final label = _stateLabel(context, state);
                    final (IconData icon, Color color) = switch (state) {
                      _CategoryState.included => (
                        Symbols.check_box_rounded,
                        c.accentInk,
                      ),
                      _CategoryState.excluded => (
                        Symbols.disabled_by_default_rounded,
                        c.accentInk,
                      ),
                      _CategoryState.neutral => (
                        Symbols.check_box_outline_blank_rounded,
                        c.fgMuted,
                      ),
                    };
                    return ShioriListRow(
                      leading: Tooltip(
                        message: label,
                        child: Icon(
                          icon,
                          fill: state == _CategoryState.neutral ? 0 : 1,
                          color: color,
                          semanticLabel: label,
                        ),
                      ),
                      title: category.name ?? '',
                      selected: state == _CategoryState.included,
                      onTap: () => setState(() => _states[id] = _next(state)),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        ShioriButton.quiet(
          label: l10n.cancel,
          onPressed: () => Navigator.pop(context),
        ),
        ShioriButton(label: l10n.ok, onPressed: _save),
      ],
    );
  }
}
