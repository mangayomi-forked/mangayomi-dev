import 'package:mangayomi/models/chapter.dart';
import 'package:mangayomi/utils/extensions/chapter_extensions.dart';

/// Downloads read in the open reader, deleted once it closes.
///
/// They used to go the moment a chapter counted as read, which is two pages
/// before its end: the reader had not loaded those last pages yet, and found
/// their files gone. Retry could not bring them back.
class PendingDownloadDeletions {
  PendingDownloadDeletions._();

  static final Map<int, Chapter> _chapters = {};

  /// The chapters waiting, in the order they were read.
  static Iterable<Chapter> get chapters => _chapters.values;

  /// Deletes [chapter]'s download when the reader closes.
  static void add(Chapter chapter) {
    final id = chapter.id;
    if (id != null) _chapters[id] = chapter;
  }

  /// Deletes every download waiting, with [delete] for each.
  static Future<void> flush([
    Future<void> Function(Chapter chapter)? delete,
  ]) async {
    final chapters = _chapters.values.toList();
    _chapters.clear();
    for (final chapter in chapters) {
      try {
        await (delete ?? (c) => c.deleteDownloadedFiles())(chapter);
      } catch (_) {
        // One chapter failing must not keep the others on disk.
      }
    }
  }
}
