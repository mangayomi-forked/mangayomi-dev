import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mangayomi_core/models/chapter.dart';
import 'package:mangayomi_core/providers/reader_preferences_providers.dart';
import 'package:mangayomi_core/utils/design_tokens.dart';
import 'package:mangayomi_core/utils/extensions/build_context_extensions.dart';
import 'package:mangayomi_core/utils/extensions/manga_extensions.dart';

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
  static const double _stripWidth = 76;
  static const double _rowHeight = 52;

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
        Spacing.xs + (onLeft ? media.padding.left : media.padding.right);
    final scheme = Theme.of(context).colorScheme;
    final accent = context.primaryColor;
    return Positioned(
      top: top,
      left: onLeft ? sideInset : null,
      right: onLeft ? null : sideInset,
      width: _stripWidth,
      height: stripHeight,
      child: Material(
        color: scheme.surface.withValues(alpha: Alphas.chrome),
        elevation: 6,
        shadowColor: Colors.black54,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.large),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: Scrollbar(
          controller: _scrollController,
          thickness: 4,
          radius: const Radius.circular(Radii.large),
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.symmetric(vertical: Spacing.xs),
            itemExtent: _rowHeight,
            itemCount: chapters.length,
            itemBuilder: (context, index) {
              final item = chapters[index];
              final isCurrent = index == currentIndex;
              return _VerticalNavigatorItem(
                label: (item.name ?? '').isEmpty ? '${index + 1}' : item.name!,
                isCurrent: isCurrent,
                isRead: item.isRead ?? false,
                accent: accent,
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
    required this.accent,
    required this.onTap,
  });

  final String label;
  final bool isCurrent;
  final bool isRead;
  final Color accent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.xs, vertical: 3),
      child: Material(
        color: isCurrent
            ? accent.withValues(alpha: Alphas.accentTint)
            : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.small),
          side: isCurrent
              ? BorderSide(color: accent, width: 1.5)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Spacing.xs),
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
                  color: isCurrent
                      ? accent
                      : (isRead ? context.secondaryColor : context.textColor),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
