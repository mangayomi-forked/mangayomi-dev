import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mangayomi_core/l10n/generated/app_localizations.dart';
import 'package:mangayomi_core/repositories/source_repository.dart';
import 'package:mangayomi_core/models/manga.dart';
import 'package:mangayomi/modules/more/settings/reader/providers/reader_state_provider.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi_core/providers/storage_provider.dart';
import 'package:mangayomi/modules/browse/discover/discover_screen.dart';
import 'package:mangayomi/modules/browse/extension/extension_screen.dart';
import 'package:mangayomi/modules/browse/sources/sources_screen.dart';
import 'package:mangayomi/modules/widgets/tv_row_button.dart';
import 'package:mangayomi/modules/main_view/providers/tv_mode_provider.dart';
import 'package:mangayomi/modules/library/widgets/search_text_form_field.dart';
import 'package:mangayomi_core/services/fetch_sources_list.dart';
import 'package:mangayomi_core/utils/item_type_localization.dart';
import 'package:mangayomi_core/utils/platform_utils.dart';
import 'package:mangayomi/modules/browse/providers/browse_initial_tab_provider.dart';
import 'package:mangayomi/modules/browse/widgets/tv_browse_tab_strip.dart';
import 'package:mangayomi_core/modules/more/settings/browse/providers/browse_state_provider.dart';

class BrowseScreen extends ConsumerStatefulWidget {
  const BrowseScreen({super.key});

  @override
  ConsumerState<BrowseScreen> createState() => _BrowseScreenState();
}

enum BrowseTabKind { sources, extensions }

class BrowseTab {
  final ItemType type;
  final BrowseTabKind kind;

  const BrowseTab(this.type, this.kind);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BrowseTab && type == other.type && kind == other.kind;

  @override
  int get hashCode => Object.hash(type, kind);
}

class _BrowseScreenState extends ConsumerState<BrowseScreen>
    with TickerProviderStateMixin {
  final _textEditingController = TextEditingController();

  /// Which TV list row currently holds focus, so the rest of the list can
  /// fade back while one is active. Lives here so both the sources and the
  /// extensions tab share it.
  final _tvActiveRow = ValueNotifier<Object?>(null);
  late TabController _tabBarController;
  late List<BrowseTab> _tabList;

  // Hide manga & novel from Browse (sources + extensions) on the anime-only TV
  // layout so only anime shows, and respect media types hidden in Settings.
  // Recomputed live so toggling "Anime only" or hiding a media type updates
  // the tabs without a restart. Defaults to isTv, user-overridable. See #729.
  List<BrowseTab> _computeTabList(bool animeOnly, List<String> hideItems) => [
    if (!animeOnly && !hideItems.contains("/MangaLibrary"))
      const BrowseTab(ItemType.manga, BrowseTabKind.sources),
    if (!hideItems.contains("/AnimeLibrary"))
      const BrowseTab(ItemType.anime, BrowseTabKind.sources),
    if (!animeOnly && !hideItems.contains("/NovelLibrary"))
      const BrowseTab(ItemType.novel, BrowseTabKind.sources),
    if (!animeOnly && !hideItems.contains("/MangaLibrary"))
      const BrowseTab(ItemType.manga, BrowseTabKind.extensions),
    if (!hideItems.contains("/AnimeLibrary"))
      const BrowseTab(ItemType.anime, BrowseTabKind.extensions),
    if (!animeOnly && !hideItems.contains("/NovelLibrary"))
      const BrowseTab(ItemType.novel, BrowseTabKind.extensions),
  ];

  @override
  void initState() {
    super.initState();
    _tabList = _computeTabList(
      ref.read(animeOnlyTvModeProvider),
      ref.read(hideItemsStateProvider),
    );
    _tabBarController = TabController(
      length: _tabList.length,
      initialIndex: _takeRequestedTabIndex(),
      vsync: this,
    );
    _tabBarController.addListener(_onTabChanged);
  }

  /// The index of the tab somebody asked us to open on, or zero.
  ///
  /// The request is cleared after this frame rather than as it is read.
  /// Riverpod counts initState as part of the build and throws on a write
  /// there, which took the whole Browse screen down.
  int _takeRequestedTabIndex() {
    final requested = ref.read(browseInitialTabProvider);
    if (requested == null) return 0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(browseInitialTabProvider.notifier).clear();
    });
    final index = _tabList.indexWhere(
      (tab) => tab.kind == requested.kind && tab.type == requested.type,
    );
    return index < 0 ? 0 : index;
  }

  void _onTabChanged() {
    _chekPermission();
    setState(() {
      _textEditingController.clear();
      _isSearch = false;
    });
  }

  Future<void> _chekPermission() async {
    await StorageProvider().requestPermission();
  }

  @override
  void dispose() {
    _tvActiveRow.dispose();
    _tabBarController.dispose();
    _textEditingController.dispose();
    super.dispose();
  }

  bool _isSearch = false;

  /// The top-bar action icons, which differ per tab (see #729): Sources =
  /// global-search + filter; Extensions = add + search + language filter.
  List<Widget> _actions(
    BuildContext context,
    bool isExtensionTab,
    ItemType tabType,
  ) {
    return [
      _isSearch
          ? SeachFormTextField(
              onChanged: (value) {
                setState(() {});
              },
              onSuffixPressed: () {
                _textEditingController.clear();
                setState(() {});
              },
              onPressed: () {
                setState(() {
                  _isSearch = false;
                });
                _textEditingController.clear();
              },
              controller: _textEditingController,
            )
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (isExtensionTab && ref.watch(developerModeStateProvider))
                  IconButton(
                    focusColor: Theme.of(context).colorScheme.primary
                        .withValues(alpha: 0.4),
                    onPressed: () {
                      context.push('/createExtension');
                    },
                    icon: Icon(
                      Icons.add_outlined,
                      color: Theme.of(context).hintColor,
                    ),
                  ),
                IconButton(
                  splashRadius: 20,
                  focusColor: Theme.of(context).colorScheme.primary
                      .withValues(alpha: 0.4),
                  onPressed: () {
                    if (isExtensionTab) {
                      setState(() {
                        _isSearch = true;
                      });
                    } else {
                      context.push('/globalSearch', extra: (null, tabType));
                    }
                  },
                  icon: Icon(
                    !isExtensionTab
                        ? Icons.travel_explore_rounded
                        : Icons.search_rounded,
                    color: Theme.of(context).hintColor,
                  ),
                ),
              ],
            ),
      IconButton(
        splashRadius: 20,
        focusColor: Theme.of(context).colorScheme.primary
            .withValues(alpha: 0.4),
        onPressed: () {
          context.push(
            isExtensionTab ? '/ExtensionLang' : '/sourceFilter',
            extra: tabType,
          );
        },
        icon: Icon(
          !isExtensionTab ? Icons.filter_list_sharp : Icons.translate_rounded,
          color: Theme.of(context).hintColor,
        ),
      ),
      // Last so the icons already here keep their d-pad order on a TV.
      if (!isExtensionTab) DiscoverButton(itemType: tabType),
    ];
  }

  List<Widget> _tabViews() => _tabList.map((tab) {
    if (tab.kind == BrowseTabKind.sources) {
      return SourcesScreen(
        itemType: tab.type,
        tabs: _tabList,
        tabIndex: (index) => _tabBarController.animateTo(index),
      );
    }
    return ExtensionScreen(
      query: _textEditingController.text,
      itemType: tab.type,
    );
  }).toList();

  // Android TV Browse: pill tabs (matching the home) + a top-bar focus ladder
  // (icons -> pills -> list) so nothing steals focus on Up. See #729.
  Widget _buildTvLayout(
    BuildContext context,
    BrowseTab currentTab,
    bool isExtensionTab,
    AppLocalizations l10n,
  ) {
    final horizontalInsets = tvOverscanHorizontalInsets(context);
    final tabLabels = [
      for (final tab in _tabList)
        tab.kind == BrowseTabKind.extensions
            ? tab.type.localizedExtensions(l10n)
            : tab.type.localizedSources(l10n),
    ];
    return DefaultTabController(
      animationDuration: Duration.zero,
      length: _tabList.length,
      child: Scaffold(
        // bottom: false so the inset reaches the tab views instead of being
        // consumed here. Each applies it to its own scroll padding, which lets
        // content pass under the translucent bar rather than stopping short of
        // it, and keeps the last row reachable either way.
        body: SafeArea(
          bottom: !FloatingNavigationScope.enabledOf(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: horizontalInsets.add(
                  const EdgeInsets.only(top: 6, bottom: 2),
                ),
                child: Row(
                  children: [
                    Text(
                      l10n.browse,
                      style: TextStyle(
                        color: Theme.of(context).hintColor,
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    ..._actions(context, isExtensionTab, currentTab.type),
                  ],
                ),
              ),
              // Centred when they fit, horizontally scrollable when long
              // translations or a compact TV viewport need more room.
              Padding(
                padding: horizontalInsets.add(
                  const EdgeInsets.symmetric(vertical: 6),
                ),
                child: TvBrowseTabStrip(
                  labels: tabLabels,
                  selectedIndex: _tabBarController.index,
                  onSelected: (index) {
                    _tabBarController.animateTo(index);
                    setState(() {});
                  },
                ),
              ),
              Expanded(
                child: TvRowFocusScope(
                  notifier: _tvActiveRow,
                  child: TabBarView(
                    controller: _tabBarController,
                    children: _tabViews(),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Recompute the tab list live when "Anime only" or hidden media types
    // change; recreate the controller when the visible tabs change.
    final newTabs = _computeTabList(
      ref.watch(animeOnlyTvModeProvider),
      ref.watch(hideItemsStateProvider),
    );
    if (!listEquals(newTabs, _tabList)) {
      final selected = _tabList.isEmpty
          ? null
          : _tabList[_tabBarController.index];
      var initialIndex = selected == null ? -1 : newTabs.indexOf(selected);
      if (initialIndex < 0 && selected != null) {
        initialIndex = newTabs.indexWhere((tab) => tab.kind == selected.kind);
      }
      if (initialIndex < 0) initialIndex = 0;

      _tabList = newTabs;
      _tabBarController.removeListener(_onTabChanged);
      _tabBarController.dispose();
      _tabBarController = TabController(
        length: _tabList.length,
        initialIndex: _tabList.isEmpty ? 0 : initialIndex,
        vsync: this,
      );
      _tabBarController.addListener(_onTabChanged);
    }
    if (_tabList.isEmpty) {
      return SizedBox.shrink();
    }
    final currentTab = _tabList[_tabBarController.index];
    final isExtensionTab = currentTab.kind == BrowseTabKind.extensions;

    final l10n = l10nLocalizations(context)!;
    if (isTv) {
      return _buildTvLayout(context, currentTab, isExtensionTab, l10n);
    }
    return DefaultTabController(
      animationDuration: Duration.zero,
      length: _tabList.length,
      child: Scaffold(
        appBar: AppBar(
          elevation: 0,
          backgroundColor: Colors.transparent,
          title: Text(
            l10n.browse,
            style: TextStyle(color: Theme.of(context).hintColor),
          ),
          actions: _actions(context, isExtensionTab, currentTab.type),
          bottom: TabBar(
            indicatorSize: TabBarIndicatorSize.label,
            isScrollable: true,
            controller: _tabBarController,
            tabs: _tabList.map((tab) {
              final type = tab.type;
              final isExt = tab.kind == BrowseTabKind.extensions;

              return Tab(
                child: Row(
                  children: [
                    Text(
                      isExt
                          ? type.localizedExtensions(l10n)
                          : type.localizedSources(l10n),
                    ),
                    if (isExt) ...[
                      const SizedBox(width: 8),
                      ExtensionUpdateNumbersBadge(itemType: type),
                    ],
                  ],
                ),
              );
            }).toList(),
          ),
        ),
        body: TabBarView(controller: _tabBarController, children: _tabViews()),
      ),
    );
  }
}

final extensionUpdateCountProvider = StreamProvider.family<int, ItemType>((
  ref,
  itemType,
) {
  return sourceRepository
      .watchActiveByItemType(itemType)
      .map(
        (list) => list
            .where(
              (element) =>
                  (element.isAdded ?? false) &&
                  !(element.isObsolete ?? false) &&
                  compareVersions(
                        element.version ?? '',
                        element.versionLast ?? '',
                      ) <
                      0,
            )
            .length,
      );
});

class ExtensionUpdateNumbersBadge extends ConsumerWidget {
  final ItemType itemType;
  const ExtensionUpdateNumbersBadge({required this.itemType, super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final countAsync = ref.watch(extensionUpdateCountProvider(itemType));
    return countAsync.when(
      data: (count) {
        if (count == 0) return const SizedBox.shrink();
        return Badge(
          backgroundColor: Theme.of(context).focusColor,
          label: Text(
            count.toString(),
            style: TextStyle(
              color: Theme.of(context).textTheme.bodySmall!.color,
            ),
          ),
        );
      },
      error: (error, stackTrace) => const SizedBox.shrink(),
      loading: () => const SizedBox.shrink(),
    );
  }
}
