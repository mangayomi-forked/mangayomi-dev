import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:crypto/crypto.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:mangayomi_core/modules/widgets/custom_extended_image_provider.dart';
import 'package:mangayomi_core/utils/constant.dart';
import 'package:mangayomi_core/utils/downloaded_page_file.dart';
import 'package:mangayomi_core/utils/error_toast.dart';
import 'package:mangayomi_core/utils/log/logger.dart';
import 'package:mangayomi_core/utils/headers.dart';
import 'package:mangayomi_core/utils/reg_exp_matcher.dart';
import 'package:path/path.dart' as p;

extension FileFormatter on num {
  String formattedFileSize({bool base1024 = true}) {
    if (this <= 0) return "0.00 B";
    final base = base1024 ? 1024 : 1000;
    final units = base1024
        ? ["B", "KiB", "MiB", "GiB", "TiB"]
        : ["B", "kB", "MB", "GB", "TB"];
    int digitGroups = (log(this) / log(base)).floor().clamp(
      0,
      units.length - 1,
    );
    return "${NumberFormat("#,##0.#").format(this / pow(base, digitGroups))} ${units[digitGroups]}";
  }
}

extension LetExtension<T> on T {
  R let<R>(R Function(T) block) {
    return block(this);
  }
}

extension MedianExtension on List<int> {
  int median() {
    final sorted = List<int>.from(this)..sort();
    var middle = sorted.length ~/ 2;
    if (sorted.length % 2 == 1) {
      return sorted[middle];
    } else {
      return ((sorted[middle - 1] + sorted[middle]) / 2).round();
    }
  }

  int arithmeticMean() {
    return isNotEmpty ? (reduce((e1, e2) => e1 + e2) / length).round() : 0;
  }
}

extension ImageProviderExtension on ImageProvider {
  Future<Uint8List?> getBytes(
    BuildContext context, {
    ImageByteFormat format = ImageByteFormat.png,
  }) async {
    final imageStream = resolve(createLocalImageConfiguration(context));
    final Completer<Uint8List?> completer = Completer<Uint8List?>();
    final ImageStreamListener listener = ImageStreamListener((
      imageInfo,
      synchronousCall,
    ) async {
      final bytes = await imageInfo.image.toByteData(format: format);
      if (!completer.isCompleted) {
        completer.complete(bytes?.buffer.asUint8List());
      }
    });
    imageStream.addListener(listener);
    final imageBytes = await completer.future;
    imageStream.removeListener(listener);
    return imageBytes;
  }
}

/// Works on the page model from core and on the newer app copy still waiting
/// for the reader services to move: both expose the same fields.
extension UChapDataPreloadExtensions on Object {
  Future<String?> get getLocalFilePath async {
    final data = this as dynamic;
    if (data.isTransitionPage == true) return null;
    if (data.resolvedFilePath != null) return data.resolvedFilePath as String?;
    if (data.localImagePath != null) {
      // Local image-folder page: this already IS a real file on disk, so
      // just hand back its path directly rather than reading it into memory
      // and writing it back out to a temp file for no reason.
      return data.localImagePath as String?;
    }
    if (data.archiveImage != null) {
      final sourceKey = [
        data.chapter?.id?.toString(),
        data.chapter?.archivePath,
        data.directory?.path,
        data.chapter?.url,
      ].whereType<String>().where((value) => value.isNotEmpty).join('|');
      final baseName =
          'mangayomi_archive_${keyToMd5(sourceKey)}_${data.index ?? data.pageIndex}';
      final bytes = data.archiveImage!;
      final tempFile = await cacheImageBytesToTempFile(
        tempDir: Directory.systemTemp,
        baseName: baseName,
        extension: detectImageExtension(bytes),
        bytesProvider: () => bytes,
      );
      return tempFile.path;
    }
    if (data.isLocale == true && data.directory != null && data.index != null) {
      return (await findDownloadedPageFileAsync(
        data.directory!,
        data.index!,
      ))?.path;
    }
    if (data.pageUrl != null) {
      final cachedImage = await _getCachedImageFile(data.pageUrl!.url);
      if (cachedImage != null) {
        return cachedImage.path;
      }
    }
    return null;
  }

  Future<Uint8List?> get getImageBytes async {
    final data = this as dynamic;
    Uint8List? imageBytes;
    if (data.archiveImage != null) {
      imageBytes = data.archiveImage;
    } else if (data.localImagePath != null) {
      imageBytes = await File(data.localImagePath!).readAsBytes();
    } else if (data.isLocale == true && data.directory != null && data.index != null) {
      final file = await findDownloadedPageFileAsync(
        data.directory!,
        data.index!,
      );
      imageBytes = await file?.readAsBytes();
    } else {
      File? cachedImage;
      if (data.pageUrl != null) {
        cachedImage = await _getCachedImageFile(data.pageUrl!.url);
        if (cachedImage == null) {
          await Future.delayed(const Duration(seconds: 3));
          cachedImage = await _getCachedImageFile(data.pageUrl!.url);
        }
      }
      imageBytes = await cachedImage?.readAsBytes();
    }
    return imageBytes;
  }

  ImageProvider<Object> getImageProvider(
    WidgetRef ref,
    bool showCloudFlareError,
  ) {
    final data = this as dynamic;

    if (data.isTransitionPage) {
      return const AssetImage(transparentAsset) as ImageProvider<Object>;
    }

    final isLocale = data.isLocale!;
    final archiveImage = data.archiveImage;
    return isLocale
        ? archiveImage != null
              ? MemoryImage(archiveImage)
              : data.localImagePath != null
              ? FileImage(File(data.localImagePath!))
              // Only for a page made without its file, which getChapterPages
              // no longer does: this looks the file up on every build.
              : FileImage(
                  findDownloadedPageFile(data.directory!, data.index!) ??
                      // Nothing found under any known extension - fall back
                      // to the historical .jpg guess so this still fails via
                      // FileImage's own "file not found" error handling
                      // rather than throwing here.
                      File(
                        p.join(
                          data.directory!.path,
                          "${padIndex(data.index!)}.jpg",
                        ),
                      ),
                )
        : CustomExtendedNetworkImageProvider(
            data.pageUrl!.url.trim(),
            cache: true,
            cacheMaxAge: const Duration(days: 7),
            showCloudFlareError: showCloudFlareError,
            imageCacheFolderName: "cacheimagemanga",
            headers: {
              ...(data.pageUrl!.headers as Map<String, String>? ??
                  const <String, String>{}),
              if (ref.context.mounted)
                ...ref.watch(
                  headersProvider(
                    source: data.chapter!.manga.value!.source!,
                    lang: data.chapter!.manga.value!.lang!,
                    sourceId: data.chapter!.manga.value!.sourceId,
                  ),
                ),
            },
          ) as ImageProvider<Object>;
  }
}

Future<File?> _getCachedImageFile(String url) async {
  try {
    return await CustomExtendedNetworkImageProvider.findCachedFile(
      url,
      'cacheimagemanga',
    );
  } catch (error, stack) {
    // The page is fetched through its provider instead.
    recordError(
      error,
      stack: stack,
      source: 'page_cache_lookup',
      level: LogLevel.warning,
    );
    return null;
  }
}

/// get md5 from key
String keyToMd5(String key) => md5.convert(utf8.encode(key)).toString();
