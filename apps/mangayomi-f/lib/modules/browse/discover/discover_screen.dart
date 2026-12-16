import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mangayomi_core/models/manga.dart';
import 'package:mangayomi/modules/main_view/providers/tv_mode_provider.dart';
import 'package:mangayomi_core/modules/more/settings/browse/providers/browse_state_provider.dart';
import 'package:mangayomi/modules/more/settings/reader/providers/reader_state_provider.dart';
import 'package:mangayomi/modules/widgets/error_state.dart';
import 'package:mangayomi/modules/widgets/progress_center.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi_core/services/anilist_discovery.dart';
import 'package:mangayomi_core/utils/constant.dart';
import 'package:mangayomi_core/utils/design_tokens.dart';
import 'package:mangayomi_core/utils/extensions/build_context_extensions.dart';
import 'package:mangayomi_core/utils/item_type_localization.dart';
import 'package:mangayomi_core/utils/platform_utils.dart';

/// Public metadata images must not use the source client's cookies or settings.
/// Decode at twice the card size rather than retaining full-resolution covers.
ImageProvider discoveryCover(String url) => ResizeImage(
  NetworkImage(url, headers: const {'User-Agent': metadataApiUserAgent}),
  width: 288,
  height: 432,
  allowUpscaling: false,
);

/// A shelf card's cover width; the height follows [coverAspect].
const double _cardWidth = 96;

typedef DiscoveryFeedLoader = Future<List<DiscoveryMedia>> Function({
  required ItemType itemType,
  bool popular,
  bool includeAdult,
});

/// Visible entry point from Browse; never searches or writes the library itself.
class DiscoverButton extends StatelessWidget {
  const DiscoverButton({super.key, required this.itemType});
  final ItemType itemType;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: context.l10n.discover_title,
    splashRadius: 20,
    focusColor: Theme.of(context).colorScheme.primary.withValues(
      alpha: Alphas.tvFocus,
    ),
    onPressed: () => context.push('/discover', extra: itemType),
    icon: Icon(Icons.explore_outlined, color: Theme.of(context).hintColor),
  );
}

/// Preferences stay at the route boundary; the catalog never reads the library.
class DiscoverRoute extends ConsumerWidget {
  const DiscoverRoute({super.key, required this.initialType});
  final ItemType initialType;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hidden = ref.watch(hideItemsStateProvider);
    final animeOnly = ref.watch(animeOnlyTvModeProvider);
    final includeAdult = ref.watch(showNSFWStateProvider);
    return DiscoverScreen(
      initialType: initialType,
      includeAdult: includeAdult,
      availableTypes: [
        if (!animeOnly && !hidden.contains('/MangaLibrary')) ItemType.manga,
        if (!hidden.contains('/AnimeLibrary')) ItemType.anime,
        if (!animeOnly && !hidden.contains('/NovelLibrary')) ItemType.novel,
      ],
    );
  }
}

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({
    super.key,
    this.loadFeed = fetchDiscoveryFeed,
    this.availableTypes = const [
      ItemType.manga,
      ItemType.anime,
      ItemType.novel,
    ],
    this.initialType = ItemType.manga,
    this.includeAdult = false,
  });
  final DiscoveryFeedLoader loadFeed;
  final List<ItemType> availableTypes;
  final ItemType initialType;
  final bool includeAdult;

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  late ItemType _type = widget.initialType;
  final _pages = <(ItemType, bool), Future<List<DiscoveryMedia>>>{};

  @override
  void didUpdateWidget(covariant DiscoverScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.includeAdult != widget.includeAdult ||
        oldWidget.loadFeed != widget.loadFeed) {
      _pages.clear();
    }
  }

  Future<List<DiscoveryMedia>> _page(bool popular) => _pages.putIfAbsent(
    (_type, popular),
    () => widget.loadFeed(
      itemType: _type,
      popular: popular,
      includeAdult: widget.includeAdult,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final types = widget.availableTypes.toSet();
    if (types.isNotEmpty && !types.contains(_type)) _type = types.first;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.discover_title),
        actions: [
          if (types.isNotEmpty)
            IconButton(
              tooltip: l10n.refresh,
              icon: const Icon(Icons.refresh_rounded),
              onPressed: () => setState(_pages.clear),
            ),
        ],
      ),
      body: SafeArea(
        child: types.isEmpty
            ? Center(child: Text(l10n.discover_hidden))
            : ListView(
                padding: const EdgeInsets.all(Spacing.lg),
                children: [
                  if (types.length > 1)
                    SegmentedButton<ItemType>(
                      showSelectedIcon: false,
                      style: TextButton.styleFrom(
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.all(
                            Radius.circular(Radii.pill),
                          ),
                        ),
                      ),
                      segments: [
                        for (final type in types)
                          ButtonSegment(
                            value: type,
                            label: Padding(
                              padding: const EdgeInsets.all(Spacing.md),
                              child: Text(type.localized(l10n)),
                            ),
                          ),
                      ],
                      selected: {_type},
                      onSelectionChanged: (selection) =>
                          setState(() => _type = selection.first),
                    ),
                  if (types.length > 1) const SizedBox(height: Spacing.lg),
                  Text(
                    l10n.discover_attribution,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: context.textColor.withValues(
                        alpha: Alphas.secondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: Spacing.xl),
                  _shelf(false),
                  const SizedBox(height: Spacing.xl),
                  _shelf(true),
                ],
              ),
      ),
    );
  }

  Widget _shelf(bool popular) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final type = _type;
    final titleStyle = theme.textTheme.bodySmall;
    // Two lines of the title sit under the cover; the card takes this height so
    // the shelves line up before either one has answered.
    final titleHeight =
        MediaQuery.textScalerOf(context).scale(titleStyle?.fontSize ?? 12) *
        (titleStyle?.height ?? 1.5) *
        2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          popular ? l10n.discover_popular : l10n.discover_trending,
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: Spacing.md),
        SizedBox(
          height:
              _cardWidth / coverAspect + Spacing.xs + titleHeight + Spacing.md,
          child: FutureBuilder<List<DiscoveryMedia>>(
            key: ValueKey((type, popular, widget.includeAdult)),
            future: _page(popular),
            builder: (context, snapshot) {
              // Do not display the old shelf while a new type is loading.
              if (snapshot.connectionState != ConnectionState.done) {
                return const ProgressCenter();
              }
              if (snapshot.hasError) {
                return ErrorState(
                  compact: true,
                  message: l10n.discover_unavailable,
                  detail: snapshot.error.toString(),
                  autofocusRetry: false,
                  onRetry: () => setState(() {
                    _pages.remove((type, popular));
                  }),
                );
              }
              final works = snapshot.data ?? const <DiscoveryMedia>[];
              if (works.isEmpty) {
                return Center(child: Text(l10n.discover_empty));
              }
              return ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: works.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(width: Spacing.md),
                itemBuilder: (context, index) {
                  final work = works[index];
                  return SizedBox(
                    width: _cardWidth,
                    child: DiscoverCard(
                      title: work.title,
                      cover: work.coverImage?.isNotEmpty == true
                          ? discoveryCover(work.coverImage!)
                          : null,
                      // Nothing was focusable on entry, so a remote did nothing
                      // until the user guessed a direction.
                      autofocus: isTv && index == 0,
                      onTap: () => _details(work, type),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _details(DiscoveryMedia work, ItemType type) async {
    final l10n = context.l10n;
    final router = GoRouter.of(context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Spacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(work.title, style: theme.textTheme.titleLarge),
                if (work.genres.isNotEmpty) ...[
                  const SizedBox(height: Spacing.md),
                  Text(
                    work.genres.join(' · '),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                const SizedBox(height: Spacing.md),
                Text(
                  (work.description?.trim().isNotEmpty ?? false)
                      ? work.description!
                      : l10n.discover_no_description,
                ),
                const SizedBox(height: Spacing.xl),
                FilledButton.icon(
                  onPressed: work.searchTitle.trim().isEmpty
                      ? null
                      : () {
                          Navigator.of(sheetContext).pop();
                          router.push(
                            '/globalSearch',
                            extra: (work.searchTitle, type),
                          );
                        },
                  icon: const Icon(Icons.search),
                  label: Text(l10n.discover_search),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// One shelf entry: a 2:3 cover with its title underneath.
class DiscoverCard extends StatelessWidget {
  const DiscoverCard({
    super.key,
    required this.title,
    required this.cover,
    required this.onTap,
    this.autofocus = false,
    this.focusNode,
  });
  final String title;
  final ImageProvider? cover;
  final VoidCallback onTap;
  final bool autofocus;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(Radii.small),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        autofocus: autofocus,
        focusNode: focusNode,
        focusColor: theme.colorScheme.primary.withValues(alpha: Alphas.focus),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(Radii.small),
              child: SizedBox(
                width: _cardWidth,
                height: _cardWidth / coverAspect,
                child: cover == null
                    ? ColoredBox(color: theme.colorScheme.surfaceContainerHighest)
                    : Image(image: cover!, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(height: Spacing.xs),
            // Expanded rather than a fixed box: at 200% text scale the second
            // line is taller than the height the shelf reserved for it.
            Expanded(
              child: Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
