import 'package:material_ui/material_ui.dart';
import 'package:shiori/shiori.dart';

/// Said above the extension list when rows from the database could not be
/// decoded, which is what an extension list taken over from another Mangayomi
/// version looks like.
///
/// An empty list on its own reads as "nothing is installed here", so the count
/// and the way out both have to be on screen.
class UnreadableSourcesNotice extends StatelessWidget {
  final int count;

  const UnreadableSourcesNotice({required this.count, super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.shiori;
    final tone = tokens.color.offline;
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: ShioriSpace.s12,
        vertical: ShioriSpace.s8,
      ),
      padding: const EdgeInsets.all(ShioriSpace.s12),
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: BorderRadius.circular(ShioriShape.card),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: ShioriSpace.s12,
        children: [
          Icon(
            Symbols.warning_rounded,
            fill: 1,
            color: tone.foreground,
            size: tokens.scaled(24),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              spacing: ShioriSpace.s4,
              children: [
                Text(
                  count == 1
                      ? '1 extension could not be read'
                      : '$count extensions could not be read',
                  style: tokens.text.row.copyWith(
                    color: tokens.color.fg,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'They were saved by an incompatible Mangayomi version, so '
                  'this build cannot decode them. Adding the repository they '
                  'came from installs them again.',
                  style: tokens.caption,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
