import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mangayomi/models/chapter.dart';
import 'package:mangayomi/services/download_manager/delete_after_reading.dart';

void main() {
  // Chapters 1 to 6, the first [read] read, [bookmarked] bookmarked.
  List<Chapter> chapters({int read = 0, Set<int> bookmarked = const {}}) =>
      List.generate(
        6,
        (i) => Chapter(
          id: i + 1,
          mangaId: 1,
          name: 'Chapter ${i + 1}',
          isRead: i < read,
          isBookmarked: bookmarked.contains(i + 1),
        ),
      );

  group('PendingDownloadDeletions', () {
    tearDown(() => PendingDownloadDeletions.flush((_) async {}));

    test('deletes nothing until flushed, then each chapter once', () async {
      final list = chapters(read: 4);
      final deleted = <int>[];
      PendingDownloadDeletions.add(list[2]);
      PendingDownloadDeletions.add(list[3]);
      PendingDownloadDeletions.add(list[2]);
      expect(deleted, isEmpty);

      await PendingDownloadDeletions.flush((c) async => deleted.add(c.id!));
      expect(deleted, [3, 4]);

      await PendingDownloadDeletions.flush((c) async => deleted.add(c.id!));
      expect(deleted, [3, 4]);
    });

    test('one failed deletion does not keep the others', () async {
      final list = chapters(read: 4);
      final deleted = <int>[];
      PendingDownloadDeletions.add(list[0]);
      PendingDownloadDeletions.add(list[1]);
      await PendingDownloadDeletions.flush((c) async {
        if (c.id == 1) throw const FileSystemException('busy');
        deleted.add(c.id!);
      });
      expect(deleted, [2]);
      expect(PendingDownloadDeletions.chapters, isEmpty);
    });
  });
}
