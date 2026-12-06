import 'package:material_ui/material_ui.dart';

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
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.amber.withValues(alpha: 0.5),
          width: 1.5,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: Colors.amber,
            size: 24,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  count == 1
                      ? '1 extension could not be read'
                      : '$count extensions could not be read',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'They were saved by an incompatible Mangayomi version, so '
                  'this build cannot decode them. Adding the repository they '
                  'came from installs them again.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).hintColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
