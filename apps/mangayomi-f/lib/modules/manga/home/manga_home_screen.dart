import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mangayomi_core/eval/model/filter.dart';
import 'package:mangayomi_core/eval/model/m_manga.dart';
import 'package:mangayomi_core/eval/model/m_pages.dart';
import 'package:mangayomi_core/models/manga.dart';
import 'package:mangayomi_core/models/settings.dart';
import 'package:mangayomi_core/models/source.dart';
import 'package:mangayomi_core/repositories/manga_repository.dart';
import 'package:mangayomi_core/providers/browse_preferences_providers.dart';
import 'package:mangayomi_core/utils/browse_library_filter.dart';
import 'package:mangayomi/modules/library/providers/library_state_provider.dart';
import 'package:mangayomi/modules/browse/widgets/source_code_error_banner.dart';
import 'package:mangayomi/modules/manga/home/providers/genre_request_provider.dart';
import 'package:mangayomi/modules/manga/home/providers/state_provider.dart';
import 'package:mangayomi/modules/manga/home/widget/filter_widget.dart';
import 'package:mangayomi/modules/widgets/listview_widget.dart';
import 'package:mangayomi/modules/widgets/progress_center.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi_core/services/get_filter_list.dart';
import 'package:mangayomi_core/services/get_latest_updates.dart';
import 'package:mangayomi_core/services/get_popular.dart';
import 'package:mangayomi_core/services/get_source_baseurl.dart';
import 'package:mangayomi/modules/manga/home/providers/saved_searches_provider.dart';
import 'package:mangayomi_core/services/search.dart';
import 'package:mangayomi_core/services/supports_latest.dart';
import 'package:mangayomi_core/utils/extensions/build_context_extensions.dart';
import 'package:mangayomi/modules/library/widgets/search_text_form_field.dart';
import 'package:mangayomi/modules/manga/home/widget/mangas_card_selector.dart';
import 'package:mangayomi/modules/widgets/cover_grid_skeleton.dart';
import 'package:mangayomi/modules/widgets/gridview_widget.dart';
import 'package:mangayomi/modules/widgets/grid_size_slider.dart';
import 'package:mangayomi/modules/widgets/manga_image_card_widget.dart';
import 'package:mangayomi_core/utils/global_style.dart';
import 'package:mangayomi_core/utils/item_type_localization.dart';
import 'package:marquee/marquee.dart';
import 'package:super_sliver_list/super_sliver_list.dart';
import 'package:mangayomi/modules/widgets/tv_menu.dart';
import 'package:mangayomi_core/utils/platform_utils.dart';

class MangaHomeScreen extends ConsumerStatefulWidget {
  final Source source;
  final bool isSearch;
  final bool isLatest;
  final String query;
  const MangaHomeScreen({
    required this.source,
    this.query = "",
    this.isSearch = false,
    this.isLatest = false,
    super.key,
  });

  @override
  ConsumerState<MangaHomeScreen> createState() => _MangaHomeScreenState();
}

class TypeMangaSelector {
  final IconData icon;
  final String title;
  TypeMangaSelector(this.icon, this.title);
}

class _MangaHomeScreenState extends ConsumerState<MangaHomeScreen> {
  bool _isLoading = false;
  final ScrollController _scrollController = ScrollController();
  int _fullDataLength = 50;
  int _page = 1;
  bool _hasNextPage = true;
  late int _selectedIndex = widget.isLatest
      ? 1
      : widget.isSearch
      ? 2
      : 0;
  late Source source = widget.source;
  late bool isLocal = source.name == "local" && source.lang == "";
  late List<dynamic> filters = isLocal ? [] : getFilterList(source: source);
  final List<MManga> _mangaList = [];
  bool _pendingAutoLoad = false;
  late StreamSubscription<List<Manga>> _mangaStreamSub;
  Map<String, Manga> _libraryIndex = {};
  List<TypeMangaSelector> _types(BuildContext context) {
    final l10n = l10nLocalizations(context)!;
    return [
      TypeMangaSelector(Icons.favorite, l10n.popular),
      TypeMangaSelector(Icons.new_releases_outlined, l10n.latest),
      TypeMangaSelector(Icons.filter_list_outlined, l10n.filter),
    ];
  }

  BrowseLibrarySnapshot _librarySnapshot() {
    if (!ref.read(hideLibraryEntriesInBrowseStateProvider)) {
      return BrowseLibrarySnapshot.empty;
    }
    return snapshotBrowseLibrary(source);
  }

  void _scheduleAutoLoad({bool force = false}) {
    if (_pendingAutoLoad || _isLoading || (!_hasNextPage && !force)) return;
    _pendingAutoLoad = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _pendingAutoLoad = false;
      if (!mounted || _isLoading || (!_hasNextPage && !force)) return;
      setState(() => _isLoading = true);
      _loadMore().then((value) {
        if (!mounted) return;
        setState(() {
          if (value != null) _mangaList.addAll(value.list);
          _isLoading = false;
        });
      });
    });
  }

  Future<MPages?> _loadMore() async {
    if (!_isLoading) return null;
    if (source.isFullData!) {
      await Future.delayed(const Duration(milliseconds: 500));
      _fullDataLength = _fullDataLength + 50;
      return null;
    }
    final librarySnapshot = _librarySnapshot();
    var nextPage = _page + 1;
    const maxHiddenPages = 20;
    for (var attempt = 0; attempt < maxHiddenPages; attempt++) {
      MPages? mangaRes;
      if (_selectedIndex == 0 && !_isSearch && _query.isEmpty) {
        mangaRes = await ref.read(
          getPopularProvider(source: source, page: nextPage).future,
        );
      } else if (_selectedIndex == 1 && !_isSearch && _query.isEmpty) {
        mangaRes = await ref.read(
          getLatestUpdatesProvider(source: source, page: nextPage).future,
        );
      } else if (_selectedIndex == 2 && (_isSearch && _query.isNotEmpty) ||
          _isFiltering) {
        mangaRes = await ref.read(
          searchProvider(
            source: source,
            query: _query,
            page: nextPage,
            filterList: filters,
          ).future,
        );
      }
      if (mangaRes == null) return null;
      final visible = filterBrowseEntriesByLibrary(
        mangaRes.list,
        librarySnapshot,
      );
      if (mounted) {
        setState(() {
          _page = nextPage;
          _hasNextPage = mangaRes!.hasNextPage;
        });
      }
      if (visible.isNotEmpty || !mangaRes.hasNextPage) {
        return MPages(list: visible, hasNextPage: mangaRes.hasNextPage);
      }
      nextPage++;
    }
    return MPages(list: const [], hasNextPage: _hasNextPage);
  }

  @override
  void initState() {
    super.initState();
    _openOnGenre(ref.read(mangaHomeGenreProvider));
    if (ref.read(mangaHomeGenreProvider) != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) ref.read(mangaHomeGenreProvider.notifier).clear();
      });
    }
    _scrollController.addListener(_onScroll);
    _mangaStreamSub = mangaRepository
        .watchBySourceAndLang(source.name, source.lang)
        .listen((mangas) {
          if (mounted) {
            setState(() {
              _libraryIndex = {};
              for (final m in mangas.where(
                (e) => e.sourceId == null || e.sourceId == source.id,
              )) {
                if (m.name == null) continue;
                final existing = _libraryIndex[m.name!];
                // Prefer the record with the lower id (first inserted = real entry).
                // Guards against pre-existing duplicate records in the DB.
                if (existing == null || m.id! < existing.id!) {
                  _libraryIndex[m.name!] = m;
                }
              }
            });
          }
        });
  }

  @override
  void dispose() {
    _mangaStreamSub.cancel();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _textEditingController.dispose();
    _searchFieldFocus.dispose();
    _postSearchFocus.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels ==
        _scrollController.position.maxScrollExtent) {
      if (_mangaList.isNotEmpty &&
          _hasNextPage &&
          !_isLoading &&
          !(_getManga?.isLoading ?? false)) {
        setState(() => _isLoading = true);
        _loadMore().then((value) {
          if (mounted && value != null) {
            setState(() {
              _mangaList.addAll(value.list);
              _isLoading = false;
            });
          }
        });
      }
    }
  }

  void _promptSaveSearch() {
    final query = _query.trim();
    if (query.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.enter_search_to_save_first)),
      );
      return;
    }
    final controller = TextEditingController(text: query);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.save_search),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(labelText: context.l10n.name),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(context.l10n.cancel),
          ),
          TextButton(
            onPressed: () {
              ref
                  .read(savedSearchesProvider.notifier)
                  .add(source.id!, controller.text, query);
              Navigator.pop(ctx);
            },
            child: Text(context.l10n.save),
          ),
        ],
      ),
    );
  }

  void _showSavedSearches() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final saved =
              ref.watch(savedSearchesProvider)[source.id] ??
              const <SavedSearch>[];
          if (saved.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                context.l10n.no_saved_searches,
                textAlign: TextAlign.center,
              ),
            );
          }
          return ListView(
            shrinkWrap: true,
            children: [
              for (final s in saved)
                ListTile(
                  leading: const Icon(Icons.bookmark_outline),
                  title: Text(s.name),
                  subtitle: Text(
                    s.query,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => ref
                        .read(savedSearchesProvider.notifier)
                        .remove(source.id!, s.name),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _runSavedSearch(s.query);
                  },
                ),
            ],
          );
        },
      ),
    );
  }

  void _runSavedSearch(String query) {
    _mangaList.clear();
    _textEditingController.text = query;
    setState(() {
      _isSearch = true;
      _selectedIndex = 2;
      _query = query;
      _page = 1;
    });
  }

  /// Opens on [genre]: picked in the source's filters when it has one by that
  /// name, searched for as text otherwise.
  void _openOnGenre(String? genre) {
    if (genre == null) return;
    _selectedIndex = 2;
    if (_pickGenreFilter(filters, genre)) {
      _isFiltering = true;
    } else {
      _isSearch = true;
      _query = genre;
      _textEditingController.text = genre;
    }
  }

  late final _textEditingController = TextEditingController(text: widget.query);
  // TV search focus flow: opening search puts focus on the field; submitting
  // hands focus to the next button in the row, so it never reverts to Popular /
  // Latest (which, on revert, would re-select and close the search field).
  final _searchFieldFocus = FocusNode();
  final _postSearchFocus = FocusNode();
  late String _query = widget.query;
  late bool _isSearch = widget.isSearch;
  AsyncValue<MPages?>? _getManga;
  int _length = 0;
  bool _isFiltering = false;
  late final supportsLatest = isLocal
      ? true
      : ref.watch(supportsLatestProvider(source: source));
  late final filterList = isLocal ? [] : getFilterList(source: source);
  Future<void> _pickTvGridSize() async {
    final gridSize =
        ref.read(mangaHomeGridSizeStateProvider(itemType: source.itemType)) ??
        0;
    final picked = await showTvMenu(
      context,
      title: context.l10n.grid_size,
      options: [
        for (var i = 0; i <= 7; i++)
          TvMenuOption(
            i == 0
                ? context.l10n.default0
                : context.l10n.n_per_row(i.toString()),
            selected: gridSize == i,
          ),
      ],
    );
    if (picked != null) {
      ref
          .read(
            mangaHomeGridSizeStateProvider(itemType: source.itemType).notifier,
          )
          .set(picked, end: true);
    }
  }

  Future<void> _onSourceOverflow(int value) async {
    if (value == 0) {
      final baseUrl = ref.read(sourceBaseUrlProvider(source: source));
      final data = {
        'url': baseUrl,
        'sourceId': source.id.toString(),
        'title': '',
      };
      if (mounted) context.push("/mangawebview", extra: data);
    } else {
      final res = await context.push('/extension_detail', extra: source);
      if (res != null && mounted) setState(() => source = res as Source);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_selectedIndex == 2 && (_isSearch && _query.isNotEmpty) ||
        _isFiltering) {
      _getManga = ref.watch(
        searchProvider(
          source: source,
          query: _query,
          page: 1,
          filterList: filters,
        ),
      );
    } else if (_selectedIndex == 1 && _query.isEmpty) {
      _getManga = ref.watch(getLatestUpdatesProvider(source: source, page: 1));
    } else if (_selectedIndex == 0 && _query.isEmpty) {
      _getManga = ref.watch(getPopularProvider(source: source, page: 1));
    }
    final l10n = context.l10n;
    final displayType = ref.watch(mangaHomeDisplayTypeStateProvider);
    final displayTypeIcon = switch (displayType) {
      DisplayType.comfortableGrid ||
      DisplayType.compactGrid => Icons.view_module,
      _ => Icons.view_list,
    };
    return Scaffold(
      appBar: AppBar(
        title: _isSearch
            ? null
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    !isLocal
                        ? "${source.name}"
                        : "${context.l10n.local_source} ${source.itemType.localized(context.l10n)}",
                  ),
                  source.notes != null && source.notes!.isNotEmpty
                      ? SizedBox(
                          height: 20,
                          child: Marquee(
                            text: l10n.extension_notes(source.notes!),
                            style: const TextStyle(fontSize: 12),
                            blankSpace: 40.0,
                            velocity: 30.0,
                            pauseAfterRound: const Duration(seconds: 1),
                            startPadding: 10.0,
                          ),
                        )
                      : Container(),
                ],
              ),
        leading: !_isSearch ? null : Container(),
        actions: [
          _isSearch
              ? SeachFormTextField(
                  onFieldSubmitted: (submit) {
                    _mangaList.clear();
                    setState(() {
                      if (submit.isNotEmpty) {
                        _selectedIndex = 2;

                        _query = submit;
                      } else {
                        _selectedIndex = 0;
                      }
                      _page = 1;
                    });
                    // Hand focus to the next button in the row so it never
                    // reverts to Popular / Latest.
                    if (isTv) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) _postSearchFocus.requestFocus();
                      });
                    }
                  },
                  onChanged: (value) {},
                  onSuffixPressed: () {
                    _textEditingController.clear();
                    _mangaList.clear();
                    _query = "";
                    setState(() {});
                  },
                  onPressed: () {
                    setState(() {
                      if (_textEditingController.text.isEmpty) {
                        _isSearch = false;
                        _query = "";
                        _isFiltering = false;
                        _selectedIndex = 0;
                        _page = 1;
                        _textEditingController.clear();
                        _mangaList.clear();
                      } else {
                        Navigator.pop(context);
                      }
                    });
                  },
                  controller: _textEditingController,
                  focusNode: _searchFieldFocus,
                )
              : IconButton(
                  splashRadius: 20,
                  onPressed: () {
                    setState(() {
                      _isSearch = true;
                    });
                    // Force focus onto the field so it doesn't revert to the
                    // previously focused pill while the search button unmounts.
                    if (isTv) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) _searchFieldFocus.requestFocus();
                      });
                    }
                  },
                  focusColor: isTv
                      ? context.primaryColor.withValues(alpha: 0.4)
                      : null,
                  icon: Icon(Icons.search, color: Theme.of(context).hintColor),
                ),
          if (isTv)
            IconButton(
              focusNode: _postSearchFocus,
              focusColor: context.primaryColor.withValues(alpha: 0.4),
              icon: Icon(displayTypeIcon),
              onPressed: () async {
                const order = [
                  DisplayType.comfortableGrid,
                  DisplayType.compactGrid,
                  DisplayType.list,
                ];
                final current = ref.read(mangaHomeDisplayTypeStateProvider);
                final picked = await showTvMenu(
                  context,
                  title: context.l10n.display_mode,
                  options: [
                    TvMenuOption(
                      context.l10n.comfortable_grid,
                      selected: current == DisplayType.comfortableGrid,
                    ),
                    TvMenuOption(
                      context.l10n.compact_grid,
                      selected: current == DisplayType.compactGrid,
                    ),
                    TvMenuOption(
                      context.l10n.list,
                      selected: current == DisplayType.list,
                    ),
                    TvMenuOption(context.l10n.grid_size),
                  ],
                );
                if (picked == order.length) {
                  if (!mounted) return;
                  await _pickTvGridSize();
                } else if (picked != null) {
                  ref
                      .read(mangaHomeDisplayTypeStateProvider.notifier)
                      .setMangaHomeDisplayType(order[picked]);
                }
              },
            )
          else
            PopupMenuButton(
              popUpAnimationStyle: popupAnimationStyle,
              icon: Icon(displayTypeIcon),
              itemBuilder: (context) {
                final displayType = ref.watch(
                  mangaHomeDisplayTypeStateProvider,
                );
                final displayTypeNotifier = ref.read(
                  mangaHomeDisplayTypeStateProvider.notifier,
                );
                return [
                  PopupMenuItem<int>(
                    value: 0,
                    child: RadioGroup(
                      groupValue: displayType,
                      onChanged: (a) {
                        context.pop();
                        displayTypeNotifier.setMangaHomeDisplayType(a!);
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          RadioListTile(
                            title: Text(context.l10n.comfortable_grid),
                            value: DisplayType.comfortableGrid,
                          ),
                          RadioListTile(
                            title: Text(context.l10n.compact_grid),
                            value: DisplayType.compactGrid,
                          ),
                          RadioListTile(
                            title: Text(context.l10n.list),
                            value: DisplayType.list,
                          ),
                        ],
                      ),
                    ),
                  ),
                  PopupMenuItem<int>(
                    value: 2,
                    child: Text(context.l10n.save_search),
                  ),
                  PopupMenuItem<int>(
                    value: 3,
                    child: Text(context.l10n.saved_searches),
                  ),
                  PopupMenuItem<int>(
                    value: 4,
                    child: Text(context.l10n.grid_size),
                  ),
                ];
              },
              onSelected: (value) async {
                if (value == 0) {
                  final baseUrl = ref.watch(
                    sourceBaseUrlProvider(source: source),
                  );
                  Map<String, dynamic> data = {
                    'url': baseUrl,
                    'sourceId': source.id.toString(),
                    'title': '',
                  };
                  context.push("/mangawebview", extra: data);
                } else if (value == 1) {
                  final res = await context.push(
                    '/extension_detail',
                    extra: source,
                  );
                  if (res != null && mounted) {
                    setState(() {
                      source = res as Source;
                    });
                  }
                } else if (value == 2) {
                  _promptSaveSearch();
                } else if (value == 3) {
                  _showSavedSearches();
                } else if (value == 4) {
                  showGridSizeDialog(
                    context,
                    source.itemType,
                    scope: GridSizeScope.sourceBrowser,
                  );
                }
              },
            ),
          if (!isLocal)
            if (isTv)
              IconButton(
                focusColor: context.primaryColor.withValues(alpha: 0.4),
                icon: const Icon(Icons.more_vert),
                onPressed: () async {
                  final picked = await showTvMenu(
                    context,
                    title: source.name ?? '',
                    options: [
                      TvMenuOption(context.l10n.open_in_browser),
                      TvMenuOption(context.l10n.settings),
                    ],
                  );
                  if (picked != null && mounted) _onSourceOverflow(picked);
                },
              )
            else
              PopupMenuButton(
                popUpAnimationStyle: popupAnimationStyle,
                itemBuilder: (context) {
                  return [
                    PopupMenuItem<int>(
                      value: 0,
                      child: Text(context.l10n.open_in_browser),
                    ),
                    PopupMenuItem<int>(
                      value: 1,
                      child: Text(context.l10n.settings),
                    ),
                  ];
                },
                onSelected: _onSourceOverflow,
              ),
        ],
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(AppBar().preferredSize.height * 0.8),
          child: Column(
            children: [
              SizedBox(
                width: context.width(1),
                height: 45,
                child: SuperListView.builder(
                  scrollDirection: Axis.horizontal,
                  shrinkWrap: true,
                  itemCount: 3,
                  itemBuilder: (context, index) {
                    if (filterList.isEmpty && index == 2) {
                      return const SizedBox.shrink();
                    }
                    if (!supportsLatest && index == 1) {
                      return const SizedBox.shrink();
                    }
                    return MangasCardSelector(
                      icon: _types(context)[index].icon,
                      selected: _selectedIndex == index,
                      text: _types(context)[index].title,
                      onPressed: () async {
                        if (filters.isEmpty) {
                          filters = filterList;
                        }
                        if (index == 2) {
                          final result = await showModalBottomSheet(
                            context: context,
                            builder: (context) => StatefulBuilder(
                              builder: (context, setState) {
                                return Column(
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.all(8.0),
                                      child: Row(
                                        children: [
                                          TextButton(
                                            onPressed: () {
                                              setState(() {
                                                filters = getFilterList(
                                                  source: source,
                                                );
                                              });
                                            },
                                            child: Text(l10n.reset),
                                          ),
                                          const Spacer(),
                                          ElevatedButton(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  context.primaryColor,
                                            ),
                                            onPressed: () {
                                              Navigator.pop(context, 'filter');
                                            },
                                            child: Text(
                                              l10n.filter,
                                              style: TextStyle(
                                                color: Theme.of(context)
                                                    .scaffoldBackgroundColor,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Divider(),
                                    Expanded(
                                      child: FilterWidget(
                                        filterList: filters,
                                        onChanged: (values) {
                                          setState(() {
                                            filters = values;
                                          });
                                        },
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          );
                          if (result == 'filter') {
                            _mangaList.clear();
                            if (mounted) {
                              setState(() {
                                _selectedIndex = 2;
                                _isFiltering = true;
                                _page = 1;
                                _isLoading = false;
                              });
                            }

                            _getManga = ref.refresh(
                              searchProvider(
                                source: source,
                                query: _query,
                                page: 1,
                                filterList: filters,
                              ),
                            );
                          }
                        } else {
                          _mangaList.clear();
                          setState(() {
                            _selectedIndex = index;
                            _isFiltering = false;
                            _isSearch = false;
                            _query = "";
                            _textEditingController.clear();
                            _page = 1;
                            _isLoading = false;
                          });
                        }
                      },
                    );
                  },
                ),
              ),
              Container(
                color: context.primaryColor,
                height: 0.3,
                width: context.width(1),
              ),
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          SourceCodeErrorBanner(source: source),
          Expanded(
            child: _getManga!.isLoading
                // Fetching a source page is the app's longest routine wait. Lay out
                // the grid the covers will land in rather than a centred spinner;
                // the list mode has no fixed cell shape to stand in for, so it keeps
                // the spinner.
                ? (displayType == DisplayType.list
                      ? const ProgressCenter()
                      : Consumer(
                          builder: (context, ref, child) => CoverGridSkeleton(
                            gridSize: ref.watch(
                              mangaHomeGridSizeStateProvider(
                                itemType: source.itemType,
                              ),
                            ),
                            childAspectRatio:
                                displayType == DisplayType.comfortableGrid
                                ? 0.642
                                : 0.69,
                          ),
                        ))
                : _getManga!.when(
                    data: (data) {
                      if (_hasNextPage) {
                        if (!data!.hasNextPage) {
                          if (mounted) {
                            setState(() {
                              _hasNextPage = false;
                            });
                          }
                        }
                      }
                      if (_mangaList.isEmpty && data!.list.isNotEmpty) {
                        final visible = filterBrowseEntriesByLibrary(
                          data.list,
                          _librarySnapshot(),
                        );
                        _mangaList.addAll(visible);
                        if (visible.isEmpty && data.hasNextPage) {
                          _scheduleAutoLoad(force: true);
                        }
                      }
                      Widget buildProgressIndicator() {
                        return !(data!.list.isNotEmpty &&
                                (data.hasNextPage || _hasNextPage))
                            ? Container()
                            : _isLoading
                            ? const Center(
                                child: SizedBox(
                                  height: 100,
                                  width: 200,
                                  child: Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                ),
                              )
                            : Padding(
                                padding: const EdgeInsets.all(4),
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                  ),
                                  onPressed: () {
                                    if (!_getManga!.isLoading) {
                                      if (mounted) {
                                        setState(() {
                                          _isLoading = true;
                                        });
                                      }
                                      _loadMore().then((value) {
                                        if (mounted && value != null) {
                                          setState(() {
                                            _mangaList.addAll(value.list);
                                            _isLoading = false;
                                          });
                                        }
                                      });
                                    }
                                  },
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        l10n.load_more,
                                        style: const TextStyle(
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        maxLines: 2,
                                      ),
                                      const Icon(Icons.arrow_forward_outlined),
                                    ],
                                  ),
                                ),
                              );
                      }

                      if (data!.list.isEmpty) {
                        return Center(child: Text(l10n.no_result));
                      }
                      if (_mangaList.isEmpty) {
                        if (data.hasNextPage || _hasNextPage) {
                          return const ProgressCenter();
                        }
                        return Center(child: Text(l10n.no_result));
                      }
                      _length = source.isFullData!
                          ? _fullDataLength
                          : _mangaList.length;
                      _length = (_mangaList.length < _length
                          ? _mangaList.length
                          : _length);
                      final isComfortableGrid =
                          displayType == DisplayType.comfortableGrid;
                      return Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Column(
                          children: [
                            Flexible(
                              child: displayType == DisplayType.list
                                  ? SuperListViewWidget(
                                      controller: _scrollController,
                                      itemCount: _length + 1,
                                      itemBuilder: (context, index) {
                                        if (index == _length) {
                                          return buildProgressIndicator();
                                        }
                                        return MangaHomeImageCardListTile(
                                          itemType: source.itemType,
                                          manga: _mangaList[index],
                                          source: source,
                                          libraryManga:
                                              _libraryIndex[_mangaList[index]
                                                  .name],
                                        );
                                      },
                                    )
                                  : Consumer(
                                      builder: (context, ref, child) {
                                        final gridSize = ref.watch(
                                          mangaHomeGridSizeStateProvider(
                                            itemType: source.itemType,
                                          ),
                                        );

                                        return GridViewWidget(
                                          gridSize: gridSize,
                                          controller: _scrollController,
                                          itemCount: _length + 1,
                                          childAspectRatio: isComfortableGrid
                                              ? 0.642
                                              : 0.69,
                                          itemBuilder: (context, index) {
                                            if (index == _length) {
                                              return buildProgressIndicator();
                                            }
                                            return MangaHomeImageCard(
                                              autofocus:
                                                  isTv &&
                                                  index == 0 &&
                                                  !_isSearch,
                                              itemType: source.itemType,
                                              manga: _mangaList[index],
                                              source: source,
                                              isComfortableGrid:
                                                  isComfortableGrid,
                                              libraryManga:
                                                  _libraryIndex[_mangaList[index]
                                                      .name],
                                            );
                                          },
                                        );
                                      },
                                    ),
                            ),
                          ],
                        ),
                      );
                    },
                    error: (error, stackTrace) => Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(15),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Column(
                                children: [
                                  IconButton(
                                    onPressed: () {
                                      if (_selectedIndex == 2 &&
                                              (_isSearch &&
                                                  _query.isNotEmpty) ||
                                          _isFiltering) {
                                        ref.invalidate(
                                          searchProvider(
                                            source: source,
                                            query: _query,
                                            page: 1,
                                            filterList: filters,
                                          ),
                                        );
                                      } else if (_selectedIndex == 1 &&
                                          !_isSearch &&
                                          _query.isEmpty) {
                                        ref.invalidate(
                                          getLatestUpdatesProvider(
                                            source: source,
                                            page: 1,
                                          ),
                                        );
                                      } else if (_selectedIndex == 0 &&
                                          !_isSearch &&
                                          _query.isEmpty) {
                                        ref.invalidate(
                                          getPopularProvider(
                                            source: source,
                                            page: 1,
                                          ),
                                        );
                                      }
                                    },
                                    icon: const Icon(Icons.refresh),
                                  ),
                                  Text(l10n.refresh),
                                ],
                              ),
                              const SizedBox(width: 20),
                              Column(
                                children: [
                                  IconButton(
                                    onPressed: () async {
                                      final baseUrl = ref.watch(
                                        sourceBaseUrlProvider(source: source),
                                      );
                                      Map<String, dynamic> data = {
                                        'url': baseUrl,
                                        'sourceId': source.id.toString(),
                                        'title': '',
                                        "hasCloudFlare":
                                            source.hasCloudflare ?? false,
                                      };
                                      context.push(
                                        "/mangawebview",
                                        extra: data,
                                      );
                                    },
                                    icon: Icon(
                                      Icons.public,
                                      size: 22,
                                      color: context.secondaryColor,
                                    ),
                                  ),
                                  Text(context.l10n.webview),
                                ],
                              ),
                            ],
                          ),
                        ),
                        // This screen keeps its own recovery actions above (refresh
                        // with the right provider, and a webview for Cloudflare), so
                        // only the cause is demoted here to match ErrorState.
                        Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Text(
                            error.toString(),
                            textAlign: TextAlign.center,
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  color: context.textColor.withValues(
                                    alpha: 0.7,
                                  ),
                                ),
                          ),
                        ),
                      ],
                    ),
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                  ),
          ),
        ],
      ),
    );
  }
}

class MangaHomeImageCard extends ConsumerStatefulWidget {
  final MManga manga;
  final ItemType itemType;
  final Source source;
  final bool isComfortableGrid;
  final Manga? libraryManga;
  final bool autofocus;
  const MangaHomeImageCard({
    super.key,
    required this.manga,
    required this.source,
    required this.itemType,
    required this.isComfortableGrid,
    this.libraryManga,
    this.autofocus = false,
  });

  @override
  ConsumerState<MangaHomeImageCard> createState() => _MangaHomeImageCardState();
}

class _MangaHomeImageCardState extends ConsumerState<MangaHomeImageCard> {
  @override
  Widget build(BuildContext context) {
    return MangaImageCardWidget(
      getMangaDetail: widget.manga,
      source: widget.source,
      itemType: widget.itemType,
      isComfortableGrid: widget.isComfortableGrid,
      libraryManga: widget.libraryManga,
      autofocus: widget.autofocus,
    );
  }
}

class MangaHomeImageCardListTile extends ConsumerStatefulWidget {
  final MManga manga;
  final ItemType itemType;
  final Source source;
  final Manga? libraryManga;
  const MangaHomeImageCardListTile({
    super.key,
    required this.manga,
    required this.source,
    required this.itemType,
    this.libraryManga,
  });

  @override
  ConsumerState<MangaHomeImageCardListTile> createState() =>
      _MangaHomeImageCardListTileState();
}

class _MangaHomeImageCardListTileState
    extends ConsumerState<MangaHomeImageCardListTile> {
  @override
  Widget build(BuildContext context) {
    return MangaImageCardListTileWidget(
      getMangaDetail: widget.manga,
      source: widget.source,
      itemType: widget.itemType,
      libraryManga: widget.libraryManga,
    );
  }
}

/// Picks [genre] in [filters], in a group of checkboxes or tri-states or among
/// the options of a list, ignoring case. Says whether a filter has that name.
bool _pickGenreFilter(List<dynamic> filters, String genre) {
  final name = genre.trim().toLowerCase();
  if (name.isEmpty) return false;
  bool isGenre(String filterName) => filterName.trim().toLowerCase() == name;

  for (final filter in filters) {
    if (filter is GroupFilter) {
      for (final entry in filter.state) {
        if (entry is CheckBoxFilter && isGenre(entry.name)) {
          entry.state = true;
          return true;
        }
        if (entry is TriStateFilter && isGenre(entry.name)) {
          entry.state = 1;
          return true;
        }
      }
    } else if (filter is SelectFilter) {
      final index = filter.values.indexWhere(
        (option) => option is SelectFilterOption && isGenre(option.name),
      );
      if (index != -1) {
        filter.state = index;
        return true;
      }
    }
  }
  return false;
}
