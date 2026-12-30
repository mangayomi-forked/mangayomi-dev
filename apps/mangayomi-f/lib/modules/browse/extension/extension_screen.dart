import 'package:material_ui/material_ui.dart';
import 'package:flutter_qjs/quickjs/ffi.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi_core/modules/more/settings/browse/providers/browse_state_provider.dart';
import 'package:mangayomi_core/providers/browse_preferences_providers.dart';
import 'package:mangayomi_core/utils/content_warnings.dart';
import 'package:mangayomi/modules/widgets/custom_sliver_grouped_list_view.dart';
import 'package:mangayomi_core/models/manga.dart';
import 'package:mangayomi_core/models/source.dart';
import 'package:mangayomi/modules/browse/extension/providers/extensions_provider.dart';
import 'package:mangayomi/modules/browse/extension/widgets/foreign_updates_dialog.dart';
import 'package:mangayomi_core/services/extension_update.dart';
import 'package:mangayomi_core/services/fetch_item_sources.dart';
import 'package:mangayomi/modules/widgets/progress_center.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi_core/services/fetch_sources_list.dart';
import 'package:mangayomi_core/utils/error_toast.dart';
import 'package:mangayomi_core/utils/language.dart';
import 'package:mangayomi/modules/browse/extension/widgets/extension_list_tile_widget.dart';
import 'package:mangayomi/modules/browse/extension/widgets/unreadable_sources_notice.dart';
import 'package:mangayomi_core/repositories/source_repository.dart';
import 'package:mangayomi/modules/widgets/extension_server_warning_banner.dart';
import 'package:mangayomi/modules/widgets/error_state.dart';
import 'package:mangayomi_core/utils/platform_utils.dart';

class ExtensionScreen extends ConsumerStatefulWidget {
  final ItemType itemType;
  final String query;
  const ExtensionScreen({
    required this.query,
    required this.itemType,
    super.key,
  });

  @override
  ConsumerState<ExtensionScreen> createState() => _ExtensionScreenState();
}

class _ExtensionScreenState extends ConsumerState<ExtensionScreen> {
  final ScrollController controller = ScrollController();
  bool isUpdating = false;
  Future<void> _refreshSources() {
    return ref.refresh(
      fetchItemSourcesListProvider(
        id: null,
        reFresh: true,
        itemType: widget.itemType,
      ).future,
    );
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  Future<void> _updateSource(Source source) {
    final provider = fetchItemSourcesListProvider(
      id: source.id,
      reFresh: true,
      itemType: source.itemType,
    );
    ref.invalidate(provider);
    return ref.read(provider.future);
  }

  /// Updates [entries], asking first, once for all of them, about those
  /// whose update comes from another repository. One that fails doesn't stop
  /// the others, and says so.
  Future<void> _updateAll(
    List<Source> entries,
    void Function(VoidCallback) setRowState,
  ) async {
    final foreign = entries.where(isForeignUpdate).toList();
    var toUpdate = entries;
    if (foreign.isNotEmpty) {
      final choice = await showForeignUpdatesDialog(
        context,
        foreign: foreign,
        hasOthers: foreign.length < entries.length,
      );
      if (choice == null || !mounted) return;
      if (choice == ForeignUpdatesChoice.skipThem) {
        toUpdate = entries.where((s) => !isForeignUpdate(s)).toList();
      }
    }
    setRowState(() => isUpdating = true);
    try {
      for (final source in toUpdate) {
        try {
          await _updateSource(source);
        } catch (e, stack) {
          toastError(e, stack: stack, source: 'extension update all');
        }
      }
    } finally {
      if (mounted) setRowState(() => isUpdating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.read(
      fetchItemSourcesListProvider(
        id: null,
        reFresh: false,
        itemType: widget.itemType,
      ),
    );

    final streamExtensions = ref.watch(
      getExtensionsStreamProvider(widget.itemType),
    );
    final repositories = ref.watch(
      extensionsRepoStateProvider(widget.itemType),
    );
    final showNSFW = ref.watch(showNSFWStateProvider);
    final allowedContentWarnings = ref.watch(
      extensionAllowedContentWarningsStateProvider,
    );
    final applyToInstalled = ref.watch(
      applyExtensionContentWarningsToInstalledStateProvider,
    );

    final l10n = l10nLocalizations(context)!;
    final tvHorizontalInset = tvHorizontalSafeInset(context);

    return RefreshIndicator(
      onRefresh: _refreshSources,
      child: Padding(
        // Match the sources tab's inset so the two Browse tabs line up on TV.
        padding: EdgeInsets.only(
          top: 10,
          left: tvHorizontalInset,
          right: tvHorizontalInset,
        ),
        child: streamExtensions.when(
          data: (data) {
            final filteredData = widget.query.isEmpty
                ? data
                : data
                      .where(
                        (element) =>
                            element.name?.toLowerCase().contains(
                              widget.query.toLowerCase(),
                            ) ??
                            false,
                      )
                      .toList();

            final updateEntries = <Source>[];
            final installedEntries = <Source>[];
            final notInstalledEntries = <Source>[];
            var showWarning = false;

            for (var element in filteredData) {
              if (repositories
                      .firstWhereOrNull((e) => e == element.repo)
                      ?.hidden ??
                  false) {
                continue;
              }
              if (!isSourceVisibleWithContentWarnings(
                element,
                showNSFW: showNSFW,
                allowedContentWarnings: allowedContentWarnings,
                applyToInstalled: applyToInstalled,
              )) {
                continue;
              }
              if (element.sourceCodeLanguage == SourceCodeLanguage.mihon) {
                showWarning = true;
              }
              final isInstalled = element.isAdded ?? false;
              final hasUpdate =
                  isInstalled &&
                  !(element.isObsolete ?? false) &&
                  compareVersions(
                        element.version ?? '',
                        element.versionLast ?? '',
                      ) <
                      0;

              if (hasUpdate) {
                updateEntries.add(element);
              } else if (isInstalled) {
                installedEntries.add(element);
              } else {
                notInstalledEntries.add(element);
              }
            }

            if (updateEntries.isEmpty &&
                installedEntries.isEmpty &&
                notInstalledEntries.isEmpty) {
              // Nothing to list is the one case where a reader cannot tell an
              // empty install from a database this build cannot decode, so the
              // notice has to survive here too.
              final unreadable = sourceRepository.unreadableFor(
                widget.itemType,
              );
              if (unreadable > 0) {
                return ListView(
                  children: [
                    UnreadableSourcesNotice(count: unreadable),
                    Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(l10n.no_result, textAlign: TextAlign.center),
                    ),
                  ],
                );
              }
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(l10n.no_result, textAlign: TextAlign.center),
                ),
              );
            }

            final unreadable = sourceRepository.unreadableFor(widget.itemType);

            return Scrollbar(
              interactive: true,
              controller: controller,
              thickness: 12,
              radius: const Radius.circular(10),
              child: CustomScrollView(
                controller: controller,
                slivers: [
                  if (unreadable > 0)
                    SliverToBoxAdapter(
                      child: UnreadableSourcesNotice(count: unreadable),
                    ),
                  if (showWarning)
                    const SliverToBoxAdapter(
                      child: ExtensionServerWarningBanner(),
                    ),
                  if (updateEntries.isNotEmpty)
                    _buildUpdateSection(updateEntries, l10n),
                  if (installedEntries.isNotEmpty)
                    _buildInstalledSection(installedEntries, l10n),
                  if (notInstalledEntries.isNotEmpty)
                    _buildNotInstalledSection(notInstalledEntries),
                  // Trailing room rather than padding around the viewport, so
                  // rows scroll under the translucent bar (which is what gives
                  // it something to blur) and only the last one clears it.
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: pageBottomInsets(context, systemBar: true).bottom,
                    ),
                  ),
                ],
              ),
            );
          },
          error: (error, _) => ErrorState(
            detail: error.toString(),
            onRetry: () => _refreshSources(),
          ),
          loading: () => const ProgressCenter(),
        ),
      ),
    );
  }

  Widget _buildUpdateSection(List<Source> updateEntries, dynamic l10n) {
    return CustomSliverGroupedListView<Source, String>(
      elements: updateEntries,
      groupBy: (_) => "",
      groupSeparatorBuilder: (_) => StatefulBuilder(
        builder: (context, setState) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  l10n.update_pending,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                ElevatedButton(
                  onPressed: isUpdating
                      ? null
                      : () => _updateAll(updateEntries, setState),
                  child: isUpdating
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.update_all),
                ),
              ],
            ),
          );
        },
      ),
      itemBuilder: (context, Source element) =>
          ExtensionListTileWidget(key: ValueKey(element.id), source: element),
      groupComparator: (group1, group2) => group1.compareTo(group2),
      itemComparator: (item1, item2) =>
          item1.name?.compareTo(item2.name ?? '') ?? 0,
      order: GroupedListOrder.ASC,
    );
  }

  Widget _buildInstalledSection(List<Source> installedEntries, dynamic l10n) {
    return CustomSliverGroupedListView<Source, String>(
      elements: installedEntries,
      groupBy: (_) => "",
      groupSeparatorBuilder: (_) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Text(
          l10n.installed,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
        ),
      ),
      itemBuilder: (context, Source element) =>
          ExtensionListTileWidget(key: ValueKey(element.id), source: element),
      groupComparator: (group1, group2) => group1.compareTo(group2),
      itemComparator: (item1, item2) =>
          item1.name?.compareTo(item2.name ?? '') ?? 0,
      order: GroupedListOrder.ASC,
    );
  }

  Widget _buildNotInstalledSection(List<Source> notInstalledEntries) {
    return CustomSliverGroupedListView<Source, String>(
      elements: notInstalledEntries,
      groupBy: (element) =>
          completeLanguageName(element.lang?.toLowerCase() ?? ''),
      groupSeparatorBuilder: (String groupByValue) => Padding(
        padding: const EdgeInsets.only(left: 12),
        child: Text(
          groupByValue,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
        ),
      ),
      itemBuilder: (context, Source element) =>
          ExtensionListTileWidget(key: ValueKey(element.id), source: element),
      groupComparator: (group1, group2) => group1.compareTo(group2),
      itemComparator: (item1, item2) =>
          item1.name?.compareTo(item2.name ?? '') ?? 0,
      order: GroupedListOrder.ASC,
    );
  }
}
