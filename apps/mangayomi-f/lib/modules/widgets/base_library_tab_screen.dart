import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi_core/models/manga.dart';
import 'package:mangayomi/modules/main_view/providers/tv_mode_provider.dart';
import 'package:mangayomi/modules/library/widgets/search_text_form_field.dart';
import 'package:mangayomi/modules/more/settings/reader/providers/reader_state_provider.dart';
import 'package:mangayomi/modules/widgets/tv_pill.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi_core/utils/platform_utils.dart';
import 'package:mangayomi_core/utils/item_type_filters.dart';
import 'package:mangayomi_core/utils/item_type_localization.dart';

abstract class BaseLibraryTabScreenState<T extends ConsumerStatefulWidget>
    extends ConsumerState<T>
    with TickerProviderStateMixin {
  final textEditingController = TextEditingController();
  late TabController tabController;
  late List<ItemType> visibleTabTypes;
  late final List<ProviderSubscription<Object?>> _visibilitySubscriptions;
  bool isSearch = false;

  /// Screen-specific title
  String get title;

  /// Build the content of each tab
  Widget buildTab(ItemType type);

  /// Optional extra actions (refresh, delete, etc.)
  List<Widget> buildExtraActions(BuildContext context) => [];

  /// Optional custom Tab widget (Updates needs this)
  Widget buildTabLabel(ItemType type, String label) {
    return Tab(text: label);
  }

  @override
  void initState() {
    super.initState();
    visibleTabTypes = _computeVisibleTabTypes();
    tabController = _newTabController(0);

    // Settings can change while this screen stays mounted (a type hidden in
    // More > Navigation), so the tabs follow them.
    _visibilitySubscriptions = [
      ref.listenManual(
        hideItemsStateProvider,
        (_, _) => _applyVisibleTabTypes(),
      ),
      ref.listenManual(
        animeOnlyTvModeProvider,
        (_, _) => _applyVisibleTabTypes(),
      ),
    ];
  }

  List<ItemType> _computeVisibleTabTypes() {
    final types = hiddenItemTypes(ref.read(hideItemsStateProvider));

    // Anime-only layout: only the anime tab (hides manga/novel in History,
    // Updates, and any other screen built on this base).
    if (ref.read(animeOnlyTvModeProvider)) {
      return types.where((t) => t == ItemType.anime).toList();
    }
    return types;
  }

  TabController _newTabController(int initialIndex) {
    final controller = TabController(
      length: visibleTabTypes.length,
      vsync: this,
      initialIndex: visibleTabTypes.isEmpty ? 0 : initialIndex,
    );
    controller.addListener(_onTabControllerChanged);
    return controller;
  }

  void _onTabControllerChanged() {
    if (visibleTabTypes.isNotEmpty) {
      onTabChanged(visibleTabTypes[tabController.index]);
    }
    setState(() {
      textEditingController.clear();
      isSearch = false;
    });
  }

  /// Rebuilds the tabs when the visible types change, keeping the current
  /// tab if it is still visible.
  void _applyVisibleTabTypes() {
    final types = _computeVisibleTabTypes();
    if (listEquals(types, visibleTabTypes)) return;

    final selected = visibleTabTypes.isEmpty
        ? null
        : visibleTabTypes[tabController.index];
    final previous = tabController;
    final kept = selected == null ? -1 : types.indexOf(selected);
    setState(() {
      visibleTabTypes = types;
      tabController = _newTabController(kept < 0 ? 0 : kept);
    });
    previous.removeListener(_onTabControllerChanged);
    previous.dispose();
  }

  /// Called whenever the active tab type changes.
  void onTabChanged(ItemType type) {}

  @override
  void dispose() {
    for (final subscription in _visibilitySubscriptions) {
      subscription.close();
    }
    tabController.removeListener(_onTabControllerChanged);
    tabController.dispose();
    textEditingController.dispose();
    super.dispose();
  }

  ItemType getCurrentItemType() => visibleTabTypes[tabController.index];

  /// Accent focus tint for a top-bar action icon on Android TV so the focused
  /// icon is clearly visible on a remote; `null` (default) off-TV. Subclasses
  /// use this for the icons they add in [buildExtraActions].
  Color? tvIconFocusColor(BuildContext context) => isTv
      ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.4)
      : null;

  /// The tab switcher below the title: TV-home style pills on Android TV, the
  /// classic underline [TabBar] elsewhere. A single visible tab (e.g. when the
  /// other media types are disabled in Settings or in anime-only mode) needs
  /// no switcher at all.
  PreferredSizeWidget? _buildTabSwitcher(BuildContext context) {
    if (visibleTabTypes.length < 2) return null;
    final l10n = l10nLocalizations(context)!;
    if (isTv) {
      return PreferredSize(
        preferredSize: const Size.fromHeight(48),
        child: AnimatedBuilder(
          animation: tabController,
          builder: (context, _) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < visibleTabTypes.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    TvPill(
                      label: visibleTabTypes[i].localized(l10n),
                      selected: tabController.index == i,
                      onTap: () {
                        tabController.animateTo(i);
                        onTabChanged(visibleTabTypes[i]);
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }
    return TabBar(
      controller: tabController,
      indicatorSize: TabBarIndicatorSize.tab,
      onTap: (i) => onTabChanged(visibleTabTypes[i]),
      tabs: visibleTabTypes.map((type) {
        return buildTabLabel(type, type.localized(l10n));
      }).toList(),
    );
  }

  List<Widget> _buildTabViews() => [
    for (final type in visibleTabTypes)
      KeyedSubtree(key: ValueKey(type), child: buildTab(type)),
  ];

  @override
  Widget build(BuildContext context) {
    if (visibleTabTypes.isEmpty) {
      return const SizedBox.shrink();
    }
    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: isSearch
            ? null
            : Text(title, style: TextStyle(color: Theme.of(context).hintColor)),
        actions: [
          isSearch
              ? SeachFormTextField(
                  controller: textEditingController,
                  onChanged: (_) => setState(() {}),
                  onSuffixPressed: () {
                    textEditingController.clear();
                    setState(() {});
                  },
                  onPressed: () {
                    setState(() => isSearch = false);
                    textEditingController.clear();
                  },
                )
              : IconButton(
                  splashRadius: 20,
                  focusColor: tvIconFocusColor(context),
                  onPressed: () => setState(() => isSearch = true),
                  icon: Icon(Icons.search, color: Theme.of(context).hintColor),
                ),
          ...buildExtraActions(context),
        ],
        bottom: _buildTabSwitcher(context),
      ),
      body: TabBarView(controller: tabController, children: _buildTabViews()),
    );
  }
}
