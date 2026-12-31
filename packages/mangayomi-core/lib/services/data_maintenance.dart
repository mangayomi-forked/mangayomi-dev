import 'dart:io';

import 'package:desktop_webview_window/desktop_webview_window.dart'
    show WebviewWindow;
import 'package:flutter_inappwebview/flutter_inappwebview.dart'
    show CookieManager, WebStorageManager, WebsiteDataType;
import 'package:mangayomi_core/models/chapter.dart';
import 'package:mangayomi_core/models/manga.dart';
import 'package:mangayomi_core/providers/storage_provider.dart';
import 'package:mangayomi_core/repositories/download_repository.dart';
import 'package:mangayomi_core/repositories/settings_repository.dart';
import 'package:mangayomi_core/services/downloaded_chapter.dart';
import 'package:mangayomi_core/utils/app_globals.dart';
import 'package:mangayomi_core/utils/error_toast.dart';
import 'package:mangayomi_core/utils/extensions/string_extensions.dart';
import 'package:mangayomi_core/utils/log/logger.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Outcome of [reindexDownloads].
class ReindexDownloadsResult {
  /// Download records checked.
  final int checked;

  /// Records whose files were missing and were marked not downloaded.
  final int missing;

  /// Records that could not be checked because their data was incomplete.
  final int failed;

  const ReindexDownloadsResult({
    required this.checked,
    required this.missing,
    required this.failed,
  });
}

/// Reconciles recorded downloaded chapters with the files on disk.
///
/// Only records marked as downloaded are checked. A record whose local copy
/// cannot be found is marked not downloaded (and not queued) so it can be
/// fetched again. Files on disk are never deleted, and files without a record
/// are never turned into records.
Future<ReindexDownloadsResult> reindexDownloads() async {
  final downloads = downloadRepository
      .getAll()
      .where((download) => download.isDownload == true)
      .toList();
  var missing = 0;
  var failed = 0;
  Object? firstError;
  StackTrace? firstStack;

  for (final download in downloads) {
    try {
      final chapter = _loadChapter(download.id);
      if (chapter == null) {
        throw StateError('Download ${download.id} has no chapter');
      }
      final manga = _loadManga(chapter);
      if (manga == null) {
        throw StateError('Chapter ${chapter.id} has no manga');
      }
      if (chapter.name == null || manga.name == null) {
        throw StateError('Chapter ${chapter.id} has no name');
      }
      final present = await _isDownloadedChapterOnDisk(chapter, manga.itemType);
      if (present) continue;
      await downloadRepository.save(
        download
          ..isDownload = false
          ..isStartDownload = false
          ..succeeded = 0
          ..failed = 0
          ..total = 100,
      );
      missing++;
    } catch (error, stack) {
      failed++;
      firstError ??= error;
      firstStack ??= stack;
    }
  }

  if (firstError != null) {
    recordError(
      firstError,
      stack: firstStack,
      source: 'reindex_downloads',
      detail: '$failed of ${downloads.length} download entries failed',
      level: LogLevel.warning,
    );
  }
  return ReindexDownloadsResult(
    checked: downloads.length,
    missing: missing,
    failed: failed,
  );
}

Chapter? _loadChapter(int? id) {
  if (id == null) return null;
  final download = downloadRepository.getById(id);
  if (download == null) return null;
  if (!download.chapter.isLoaded) download.chapter.loadSync();
  return download.chapter.value;
}

Manga? _loadManga(Chapter chapter) {
  if (!chapter.manga.isLoaded) chapter.manga.loadSync();
  return chapter.manga.value;
}

Future<bool> _isDownloadedChapterOnDisk(
  Chapter chapter,
  ItemType itemType,
) async {
  switch (itemType) {
    case ItemType.manga:
      return await findDownloadedChapter(chapter) != null;
    case ItemType.anime:
      final chapterName = chapter.name!.replaceForbiddenCharacters(' ');
      for (final directory in await downloadedMangaDirectories(chapter)) {
        if (await File(p.join(directory.path, '$chapterName.mp4')).exists()) {
          return true;
        }
      }
      return false;
    case ItemType.novel:
      final storage = StorageProvider();
      for (final directory in await downloadedMangaDirectories(chapter)) {
        final chapterDirectory = await storage.getMangaChapterDirectory(
          chapter,
          mangaMainDirectory: directory,
        );
        if (chapterDirectory == null || !await chapterDirectory.exists()) {
          continue;
        }
        await for (final entity in chapterDirectory.list()) {
          if (entity is File && entity.path.toLowerCase().endsWith('.html')) {
            return true;
          }
        }
      }
      return false;
  }
}

/// Clears every app-owned cookie store: the persisted cookies used by network
/// requests and Cloudflare flows, and the platform WebView cookie store.
///
/// Platform failures are recorded without hiding the fact that the persisted
/// store was cleared.
Future<void> clearAllCookies() async {
  await settingsRepository.update((s) => s.cookiesList = []);
  try {
    if (Platform.isLinux) {
      // WebKitGTK has no cookie-only clear, so this clears the app WebView's
      // website data, including its cookies.
      await WebviewWindow.clearAll();
    } else if (Platform.isAndroid ||
        Platform.isIOS ||
        Platform.isMacOS ||
        Platform.isWindows) {
      await CookieManager.instance(
        webViewEnvironment: webViewEnvironment,
      ).deleteAllCookies();
    }
  } catch (error, stack) {
    recordError(
      error,
      stack: stack,
      source: 'clear_cookies',
      level: LogLevel.warning,
    );
  }
}

/// Whether this platform has app-owned WebView data that [clearWebViewData]
/// can locate and clear.
bool get supportsClearWebViewData =>
    Platform.isLinux ||
    Platform.isWindows ||
    Platform.isAndroid ||
    Platform.isIOS ||
    Platform.isMacOS;

/// Clears app-owned WebView data and caches on this platform.
///
/// Returns false when the platform has no app-owned WebView data. On a
/// supported platform an error is thrown only if every clearing step failed.
Future<bool> clearWebViewData() async {
  if (!supportsClearWebViewData) return false;

  var succeeded = 0;
  Object? firstError;
  StackTrace? firstStack;

  Future<void> attempt(Future<void> Function() action) async {
    try {
      await action();
      succeeded++;
    } catch (error, stack) {
      firstError ??= error;
      firstStack ??= stack;
    }
  }

  if (Platform.isLinux) {
    await attempt(WebviewWindow.clearAll);
  } else if (Platform.isWindows) {
    await attempt(
      () => CookieManager.instance(
        webViewEnvironment: webViewEnvironment,
      ).deleteAllCookies(),
    );
    await attempt(() async {
      final documents = await getApplicationDocumentsDirectory();
      await _deleteDirectoryIfPresent(
        Directory(p.join(documents.path, 'flutter_inappwebview')),
      );
    });
    await attempt(WebviewWindow.clearAll);
  } else if (Platform.isAndroid) {
    await attempt(
      () => CookieManager.instance(
        webViewEnvironment: webViewEnvironment,
      ).deleteAllCookies(),
    );
    await attempt(() => WebStorageManager.instance().deleteAllData());
    await attempt(() async {
      final cache = await getApplicationCacheDirectory();
      await _deleteDirectoryIfPresent(Directory(p.join(cache.path, 'WebView')));
    });
  } else if (Platform.isIOS || Platform.isMacOS) {
    await attempt(
      () => CookieManager.instance(
        webViewEnvironment: webViewEnvironment,
      ).deleteAllCookies(),
    );
    await attempt(
      () => WebStorageManager.instance().removeDataModifiedSince(
        dataTypes: WebsiteDataType.ALL,
        date: DateTime.fromMillisecondsSinceEpoch(0),
      ),
    );
  }

  if (succeeded == 0) {
    Error.throwWithStackTrace(firstError!, firstStack!);
  }
  final remainingError = firstError;
  if (remainingError != null) {
    recordError(
      remainingError,
      stack: firstStack,
      source: 'clear_webview_data',
      detail: 'Some WebView clearing steps failed',
      level: LogLevel.warning,
    );
  }
  return true;
}

Future<void> _deleteDirectoryIfPresent(Directory directory) async {
  if (await directory.exists()) {
    await directory.delete(recursive: true);
  }
}

/// Clears only the per-series reading mode and page mode overrides.
///
/// Reading progress, bookmarks, history and downloads are left untouched.
/// Other per-series preferences (auto-scroll) are not part of this reset.
Future<void> resetSeriesReaderSettings() =>
    settingsRepository.update((s) {
      s
        ..personalReaderModeList = []
        ..personalPageModeList = [];
    });
