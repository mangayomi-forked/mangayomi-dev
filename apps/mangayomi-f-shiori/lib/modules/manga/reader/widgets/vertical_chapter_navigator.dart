import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mangayomi/modules/reader_common/providers/chapter_display.dart';
import 'package:mangayomi_core/models/chapter.dart';
import 'package:mangayomi_core/providers/l10n_providers.dart';
import 'package:mangayomi_core/providers/reader_preferences_providers.dart';
import 'package:mangayomi_core/utils/extensions/manga_extensions.dart';
import 'package:shiori/shiori.dart';

/// A vertical chapter strip along one edge of the reader, for the vertical
/// and continuous reading modes. It reads its enabled state, side and height
/// from the reader preferences and draws nothing while disabled.
class VerticalChapterNavigator extends ConsumerStatefulWidget {
  const VerticalChapterNavigator({
    super.key,
    required this.chapter,
    required this.onChapterSelected,
  });

  final Chapter chapter;
  final ValueChanged<Chapter> onChapterSelected;

  @override
  ConsumerState<VerticalChapterNavigator> createState() =>
      _VerticalChapterNavigatorState();
}

class _VerticalChapterNavigatorState
    extends ConsumerState<VerticalChapterNavigator> {
  static const double _stripWidth = 84;
  static const double _rowHeight = 56;

  final ScrollController _scrollController = ScrollController();
  int _lastScrolledIndex = -1;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToIndex(int index) {
    if (index < 0) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final position = _scrollController.position;
      final centerOffset =
          (position.viewportDimension - _rowHeight) / 2;
      final target = (index * _rowHeight - centerOffset).clamp(
        0.0,
        position.maxScrollExtent,
      );
      _scrollController.jumpTo(target);
    });
  }

  bool _isSameChapter(Chapter a, Chapter b) {
    if (a.id != null && b.id != null) return a.id == b.id;
    return a.name == b.name &&
        a.dateUpload == b.dateUpload &&
        a.scanlator == b.scanlator &&
        a.url == b.url;
  }

  @override
  Widget build(BuildContext context) {
    final enabled = ref.watch(readerVerticalNavigatorEnabledStateProvider);
    if (!enabled) return const SizedBox.shrink();
    final onLeft = ref.watch(readerVerticalNavigatorOnLeftStateProvider);
    final heightFraction = ref
        .watch(readerVerticalNavigatorHeightStateProvider)
        .clamp(0.1, 0.8)
        .toDouble();
    final manga = widget.chapter.manga.value;
    if (manga == null) return const SizedBox.shrink();
    final chapters = manga.getSortedFilteredChapters();
    if (chapters.isEmpty) return const SizedBox.shrink();
    final currentIndex = chapters.indexWhere(
      (c) => _isSameChapter(c, widget.chapter),
    );
    if (currentIndex != _lastScrolledIndex) {
      _lastScrolledIndex = currentIndex;
      _scrollToIndex(currentIndex);
    }
    final byNumber = ref.watch(
      chapterNumberDisplayProvider.select((ids) => ids.contains(manga.id)),
    );
    final media = MediaQuery.of(context);
    final available =
        media.size.height - media.padding.top - media.padding.bottom;
    final stripHeight = math
        .max(48.0, available * heightFraction)
        .clamp(48.0, math.max(48.0, available))
        .toDouble();
    final top =
        media.padding.top + math.max(0.0, (available - stripHeight) / 2);
    final sideInset =
        ShioriSpace.s4 + (onLeft ? media.padding.left : media.padding.right);
    final tokens = context.shiori;
    final c = tokens.color;
    return Positioned(
      top: top,
      left: onLeft ? sideInset : null,
      right: onLeft ? null : sideInset,
      width: _stripWidth,
      height: stripHeight,
      child: Material(
        color: c.ink1.withValues(alpha: Alphas.chrome),
        elevation: 6,
        shadowColor: ShioriScrim.shadow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ShioriShape.card),
          side: BorderSide(color: c.hairline),
        ),
        clipBehavior: Clip.antiAlias,
        child: Scrollbar(
          controller: _scrollController,
          thickness: 4,
          radius: const Radius.circular(ShioriShape.card),
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.symmetric(vertical: ShioriSpace.s4),
            itemExtent: _rowHeight,
            itemCount: chapters.length,
            itemBuilder: (context, index) {
              final item = chapters[index];
              final isCurrent = index == currentIndex;
              final label = chapterDisplayName(
                item,
                manga,
                context.l10n,
                byNumber: byNumber,
              );
              return _VerticalNavigatorItem(
                label: label.isEmpty ? '${index + 1}' : label,
                isCurrent: isCurrent,
                isRead: item.isRead ?? false,
                onTap: isCurrent ? null : () => widget.onChapterSelected(item),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _VerticalNavigatorItem extends StatelessWidget {
  const _VerticalNavigatorItem({
    required this.label,
    required this.isCurrent,
    required this.isRead,
    required this.onTap,
  });

  final String label;
  final bool isCurrent;
  final bool isRead;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.shiori;
    final c = tokens.color;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: ShioriSpace.s4,
        vertical: 3,
      ),
      child: Material(
        color: isCurrent
            ? c.accent.withValues(alpha: Alphas.accentTint)
            : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ShioriShape.badge),
          side: isCurrent
              ? BorderSide(color: c.accent, width: 1.5)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: ShioriSpace.s4),
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: tokens.text.meta.copyWith(
                  fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                  color: isCurrent ? c.accentInk : (isRead ? c.fgMuted : c.fg),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
