import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi_core/l10n/generated/app_localizations.dart';
import 'package:mangayomi_core/repositories/chapter_repository.dart';
import 'package:mangayomi_core/repositories/download_repository.dart';
import 'package:mangayomi_core/models/download.dart';
import 'package:mangayomi/modules/manga/detail/widgets/custom_floating_action_btn.dart';
import 'package:mangayomi_core/modules/manga/download/providers/download_provider.dart';
import 'package:mangayomi_core/modules/manga/download/providers/download_gate.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi_core/services/download_manager/download_queue_order.dart';
import 'package:mangayomi_core/utils/extensions/chapter_extensions.dart';
import 'package:mangayomi_core/utils/global_style.dart';
import 'package:mangayomi/modules/widgets/tv_menu.dart';
import 'package:mangayomi_core/utils/platform_utils.dart';

class DownloadQueueScreen extends ConsumerStatefulWidget {
  const DownloadQueueScreen({super.key});

  @override
  ConsumerState<DownloadQueueScreen> createState() =>
      _DownloadQueueScreenState();
}

class _DownloadQueueScreenState extends ConsumerState<DownloadQueueScreen> {
  @override
  Widget build(BuildContext context) {
    final l10n = l10nLocalizations(context)!;
    return StreamBuilder(
      // No explicit sort: the natural (insertion) id order is the stable base
      // the manual queue order is applied on top of, so rows don't reshuffle as
      // download progress ticks.
      stream: downloadRepository.watchPending(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Scaffold(
            appBar: AppBar(
              title: Text(l10n.download_queue),
              leading: isTv
                  ? IconButton(
                      autofocus: true,
                      icon: const BackButtonIcon(),
                      onPressed: () => Navigator.of(context).pop(),
                    )
                  : null,
            ),
            body: Center(child: Text(l10n.no_downloads)),
          );
        }
        // Filter out orphaned downloads (chapter or manga deleted) and auto-
        // clean their records.
        final orphanIds = <int>[];
        final valid = <Download>[];
        for (final d in snapshot.data!) {
          if (d.chapter.value == null || d.chapter.value?.manga.value == null) {
            if (d.id != null) orphanIds.add(d.id!);
          } else {
            valid.add(d);
          }
        }
        if (orphanIds.isNotEmpty) {
          downloadRepository.deleteAll(orphanIds);
        }
        if (valid.isEmpty) {
          return Scaffold(
            appBar: AppBar(
              title: Text(l10n.download_queue),
              leading: isTv
                  ? IconButton(
                      autofocus: true,
                      icon: const BackButtonIcon(),
                      onPressed: () => Navigator.of(context).pop(),
                    )
                  : null,
            ),
            body: Center(child: Text(l10n.no_downloads)),
          );
        }
        final entries = DownloadQueueOrder.sorted(valid);
        return Scaffold(
          appBar: AppBar(
            title: Row(
              children: [
                Text(l10n.download_queue),
                const SizedBox(width: 10),
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Badge(
                    backgroundColor: Theme.of(context).focusColor,
                    label: Text(
                      entries.length.toString(),
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).textTheme.bodySmall!.color,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              // Pause while downloads run; otherwise start every download in
              // the queue again, failed ones included, from the top.
              ValueListenableBuilder<bool>(
                valueListenable: downloadsPaused,
                builder: (context, paused, _) {
                  final running = !paused && scheduledDownloadIds.isNotEmpty;
                  return IconButton(
                    tooltip: running ? 'Pause' : 'Resume all',
                    onPressed: running
                        ? pauseDownloads
                        : () => _resumeAll(entries),
                    icon: Icon(
                      running ? Icons.pause : Icons.play_arrow,
                    ),
                  );
                },
              ),
            ],
          ),
          body: ReorderableListView.builder(
            buildDefaultDragHandles: false,
            itemCount: entries.length,
            // onReorderItem already accounts for the item being lifted out at
            // oldIndex, so newIndex arrives adjusted and must not be shifted
            // again here.
            onReorderItem: (oldIndex, newIndex) {
              final ids = entries.map((e) => e.id!).toList();
              final moved = ids.removeAt(oldIndex);
              ids.insert(newIndex, moved);
              // Rebuilt at once so the row stays where it was dropped, and
              // again once the order is saved, which the list is sorted by.
              setState(() {});
              DownloadQueueOrder.setOrder(ids).then((_) {
                if (mounted) setState(() {});
              });
            },
            itemBuilder: (context, index) {
              final element = entries[index];
              return _buildRow(context, l10n, entries, element, index);
            },
          ),
          floatingActionButton: CustomFloatingActionBtn(
            isExtended: false,
            label: l10n.download_queue,
            onPressed: () => _resumeAll(entries),
          ),
        );
      },
    );
  }

  Widget _buildRow(
    BuildContext context,
    AppLocalizations l10n,
    List<Download> entries,
    Download element,
    int index,
  ) {
    return SizedBox(
      key: ValueKey(element.id),
      height: 60,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          ReorderableDragStartListener(
            index: index,
            child: const Padding(
              padding: EdgeInsets.all(8.0),
              child: Icon(Icons.drag_handle),
            ),
          ),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      element.chapter.value?.manga.value?.name ?? "",
                      style: const TextStyle(fontSize: 16),
                    ),
                    Text(
                      (element.failed ?? 0) > 0
                          ? 'Failed — retry'
                          : '${element.succeeded ?? 0}%',
                      style: const TextStyle(fontSize: 10),
                    ),
                  ],
                ),
                Text(
                  element.chapter.value?.name ?? "",
                  style: const TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 8),
                TweenAnimationBuilder<double>(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeInOut,
                  tween: Tween<double>(
                    begin: 0,
                    end: element.succeeded! / element.total!,
                  ),
                  builder: (context, value, _) =>
                      LinearProgressIndicator(value: value),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: isTv
                // An anchored dropdown is a poor remote target, so pop the same
                // actions in the centre on TV.
                ? IconButton(
                    icon: const Icon(Icons.more_vert),
                    onPressed: () async {
                      final picked = await showTvMenu(
                        context,
                        title: element.chapter.value?.manga.value?.name ?? '',
                        options: [
                          for (final action in _QueueAction.values)
                            TvMenuOption(action.label(l10n)),
                        ],
                      );
                      if (picked != null && context.mounted) {
                        _onDownloadAction(
                          _QueueAction.values[picked],
                          element,
                          entries,
                        );
                      }
                    },
                  )
                : PopupMenuButton<_QueueAction>(
                    popUpAnimationStyle: popupAnimationStyle,
                    child: const Icon(Icons.more_vert),
                    onSelected: (value) =>
                        _onDownloadAction(value, element, entries),
                    itemBuilder: (context) => [
                      for (final action in _QueueAction.values)
                        PopupMenuItem(
                          value: action,
                          child: Text(action.label(l10n)),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  /// Starts every download in the queue again, failed ones included, in the
  /// order the list shows.
  Future<void> _resumeAll(List<Download> entries) async {
    for (final entry in entries) {
      final chapter = entry.chapter.value;
      if (chapter != null) {
        await downloadRepository.enqueue(chapter);
      }
    }
    if (!mounted) return;
    resumeDownloads(ref);
  }

  /// The per-download actions, shared by the popup menu off-TV and the centred
  /// TV menu.
  void _onDownloadAction(
    _QueueAction action,
    Download element,
    List<Download> entries,
  ) {
    final mangaId = element.chapter.value?.mangaId;
    bool inSeries(Download e) =>
        mangaId != null && e.chapter.value?.mangaId == mangaId;
    switch (action) {
      case _QueueAction.moveToTop:
      case _QueueAction.moveToBottom:
      case _QueueAction.moveSeriesToTop:
      case _QueueAction.moveSeriesToBottom:
        final series =
            action == _QueueAction.moveSeriesToTop ||
            action == _QueueAction.moveSeriesToBottom;
        final seriesIds = {
          for (final e in entries)
            if (inSeries(e)) e.id!,
        };
        // The gate re-reads this order before each start, so the downloads
        // still waiting follow it at once.
        DownloadQueueOrder.setOrder(
          DownloadQueueOrder.move(
            [for (final e in entries) e.id!],
            series ? seriesIds.contains : (id) => id == element.id,
            toTop:
                action == _QueueAction.moveToTop ||
                action == _QueueAction.moveSeriesToTop,
          ),
        ).then((_) {
          if (mounted) setState(() {});
        });
      case _QueueAction.cancel:
        if (element.chapter.value != null) {
          element.chapter.value!.cancelDownloads(element.id!);
        } else {
          // Orphaned download: just delete the record.
          downloadRepository.delete(element.id!);
        }
      case _QueueAction.cancelAll:
        for (final e in entries.where(inSeries).toList()) {
          final chapter = chapterRepository.findByIdSync(e.chapter.value!.id!);
          chapter?.cancelDownloads(e.id!);
        }
    }
  }
}

/// What a queued download's menu offers, in menu order.
enum _QueueAction {
  moveToTop,
  moveSeriesToTop,
  moveToBottom,
  moveSeriesToBottom,
  cancel,
  cancelAll;

  String label(AppLocalizations l10n) => switch (this) {
    moveToTop => 'Move to top',
    moveSeriesToTop => 'Move series to top',
    moveToBottom => 'Move to bottom',
    moveSeriesToBottom => 'Move series to bottom',
    cancel => l10n.cancel,
    cancelAll => l10n.cancel_all_for_this_series,
  };
}
