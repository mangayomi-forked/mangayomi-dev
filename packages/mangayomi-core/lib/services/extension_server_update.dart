import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive.dart';
import 'package:http/http.dart' as http;
import 'package:mangayomi_core/providers/storage_provider.dart';
import 'package:mangayomi_core/repositories/settings_repository.dart';
import 'package:mangayomi_core/services/m_extension_server.dart';
import 'package:mangayomi_core/utils/extension_server_compatibility.dart';
import 'package:mangayomi_core/utils/extensions/string_extensions.dart';
import 'package:path/path.dart' as path;

const extensionServerReleaseApiUrl =
    'https://api.github.com/repos/mangayomi-forked/M-Extension-Server/releases?page=1&per_page=10';
const extensionServerJarPrefix = 'MExtensionServer-';
const extensionServerFallbackVersion = '1.0.0';

class ExtensionServerUpdateRelease {
  final String version;
  final String assetName;
  final String downloadUrl;
  final String notes;

  const ExtensionServerUpdateRelease({
    required this.version,
    required this.assetName,
    required this.downloadUrl,
    required this.notes,
  });
}

class ExtensionServerUpdate {
  final String installedVersion;
  final ExtensionServerUpdateRelease release;

  const ExtensionServerUpdate({
    required this.installedVersion,
    required this.release,
  });
}

/// Returns the newest accepted M-Extension-Server update when the desktop app
/// has the engine installed and the latest accepted release is newer.
Future<ExtensionServerUpdate?> findAvailableExtensionServerUpdate({
  required String compatibility,
  http.Client? client,
}) async {
  if (!Platform.isWindows && !Platform.isMacOS && !Platform.isLinux) {
    return null;
  }
  final settings = settingsRepository.currentOrNull;
  if (settings == null) return null;
  if (settings.checkForAppUpdates == false) return null;
  final jrePath = settings.jrePath ?? '';
  final extensionServerPath = settings.extensionServerPath ?? '';
  if (jrePath.isEmpty || extensionServerPath.isEmpty) return null;
  if (!await File(jrePath).exists()) return null;
  if (!await File(extensionServerPath).exists()) return null;
  final installedVersion = resolveInstalledVersion(extensionServerPath);
  final release = await fetchLatestAcceptedRelease(
    compatibility: compatibility,
    client: client,
  );
  if (release == null) return null;
  if (compareExtensionServerVersions(installedVersion, release.version) >= 0) {
    return null;
  }
  return ExtensionServerUpdate(
    installedVersion: installedVersion,
    release: release,
  );
}

/// Fetches the newest non-draft, non-prerelease release whose version fits
/// [compatibility] and that carries the bundle asset for this platform.
Future<ExtensionServerUpdateRelease?> fetchLatestAcceptedRelease({
  required String compatibility,
  http.Client? client,
}) async {
  final assetName = extensionServerAssetNameForCurrentPlatform();
  if (assetName == null) return null;
  final httpClient = client ?? http.Client();
  try {
    final response = await httpClient.get(
      Uri.parse(extensionServerReleaseApiUrl),
      headers: const {'Accept': 'application/vnd.github+json'},
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException(
        'Failed to check extension server releases (${response.statusCode}).',
      );
    }
    final releases = jsonDecode(response.body) as List;
    ExtensionServerUpdateRelease? newest;
    for (final item in releases) {
      final release = item as Map<String, dynamic>;
      final isDraftOrPrerelease =
          (release['draft'] as bool? ?? false) ||
          (release['prerelease'] as bool? ?? false);
      if (isDraftOrPrerelease) continue;
      final version = resolveReleaseVersion(release);
      if (!isExtensionServerVersionCompatible(version, compatibility)) {
        continue;
      }
      final assets = (release['assets'] as List?) ?? const [];
      String? downloadUrl;
      for (final assetItem in assets) {
        final asset = assetItem as Map<String, dynamic>;
        if (asset['name'] == assetName) {
          downloadUrl = asset['browser_download_url']?.toString();
          break;
        }
      }
      if (downloadUrl == null) continue;
      final candidate = ExtensionServerUpdateRelease(
        version: version,
        assetName: assetName,
        downloadUrl: downloadUrl,
        notes: (release['body'] as String? ?? '').trim(),
      );
      if (newest == null ||
          compareExtensionServerVersions(newest.version, candidate.version) <
              0) {
        newest = candidate;
      }
    }
    return newest;
  } finally {
    if (client == null) httpClient.close();
  }
}

/// Downloads [release], replaces the installed engine files, persists the
/// resolved paths and restarts the server.
Future<void> installExtensionServerUpdate({
  required ExtensionServerUpdateRelease release,
  required void Function(int receivedBytes, int totalBytes) onProgress,
  dynamic ref,
  http.Client? client,
}) async {
  final settings = settingsRepository.currentOrNull;
  final jrePath = settings?.jrePath ?? '';
  final extensionServerPath = settings?.extensionServerPath ?? '';
  final existingDir = extensionServerDirectoryFromPaths(
    jrePath: jrePath,
    extensionServerPath: extensionServerPath,
  );
  final installDir = existingDir != null && existingDir.isNotEmpty
      ? Directory(existingDir)
      : await StorageProvider().getExtensionServerDirectory();
  final tempDir = await Directory.systemTemp.createTemp('extension-server-');
  final bundleZip = File(path.join(tempDir.path, release.assetName));
  try {
    await _downloadBundle(
      release: release,
      destinationZip: bundleZip,
      onProgress: onProgress,
      client: client,
    );
    await MExtensionServerPlatform(ref).stopServer();
    try {
      await _installBundle(bundleZip, installDir);
    } catch (_) {
      await MExtensionServerPlatform(ref).startServer();
      rethrow;
    }
    await MExtensionServerPlatform(ref).startServer();
  } finally {
    if (await tempDir.exists()) {
      try {
        await tempDir.delete(recursive: true);
      } catch (_) {}
    }
  }
}

String? extensionServerDirectoryFromPaths({
  required String jrePath,
  required String extensionServerPath,
}) {
  if (extensionServerPath.isNotEmpty) {
    return path.dirname(extensionServerPath);
  }
  if (jrePath.isNotEmpty) {
    return path.dirname(jrePath);
  }
  return null;
}

String? extensionServerAssetNameForCurrentPlatform() {
  final abi = Abi.current();
  if (Platform.isWindows) {
    return abi == Abi.windowsX64 ? 'windows-x64-bundle.zip' : null;
  }
  if (Platform.isLinux) {
    return abi == Abi.linuxX64 ? 'linux-x64-bundle.zip' : null;
  }
  if (Platform.isMacOS) {
    return switch (abi) {
      Abi.macosArm64 => 'macOS-arm64-bundle.zip',
      Abi.macosX64 => 'macOS-x64-bundle.zip',
      _ => null,
    };
  }
  return null;
}

String resolveInstalledVersion(String extensionServerPath) {
  if (extensionServerPath.isEmpty) return '';
  return extractExtensionServerVersion(path.basename(extensionServerPath)) ??
      extensionServerFallbackVersion;
}

String resolveReleaseVersion(Map<String, dynamic> release) {
  final versionSource =
      release['tag_name']?.toString() ??
      release['name']?.toString() ??
      extensionServerFallbackVersion;
  return extractExtensionServerVersion(versionSource) ??
      versionSource.substringAfter('v').substringBefore('-');
}

String? extractExtensionServerVersion(String value) {
  final match = RegExp(r'v?(\d+(?:\.\d+)+)').firstMatch(value);
  return match?.group(1);
}

int compareExtensionServerVersions(String a, String b) {
  final left = parseExtensionServerVersion(a);
  final right = parseExtensionServerVersion(b);
  if (left == null || right == null) return a.compareTo(b);
  final length = left.length > right.length ? left.length : right.length;
  for (var i = 0; i < length; i++) {
    final l = i < left.length ? left[i] : 0;
    final r = i < right.length ? right[i] : 0;
    if (l != r) return l.compareTo(r);
  }
  return 0;
}

Future<void> _downloadBundle({
  required ExtensionServerUpdateRelease release,
  required File destinationZip,
  required void Function(int receivedBytes, int totalBytes) onProgress,
  http.Client? client,
}) async {
  final httpClient = client ?? http.Client();
  try {
    final request = http.Request('GET', Uri.parse(release.downloadUrl));
    final response = await httpClient.send(request);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException(
        'Failed to download bundle (${response.statusCode})',
      );
    }
    final total = response.contentLength ?? 0;
    onProgress(0, total);
    final sink = destinationZip.openWrite();
    var received = 0;
    await for (final chunk in response.stream) {
      sink.add(chunk);
      received += chunk.length;
      onProgress(received, total);
    }
    await sink.flush();
    await sink.close();
  } finally {
    if (client == null) httpClient.close();
  }
}

Future<void> _installBundle(File bundleZip, Directory installDir) async {
  await _prepareInstallDirectory(installDir);
  await _extractArchive(bundleZip, installDir);
  final javaExecutable = await _findJavaExecutable(installDir);
  final serverJar = await _findServerJar(installDir);
  if (javaExecutable == null || serverJar == null) {
    throw StateError('The downloaded bundle does not contain the expected files.');
  }
  if (!Platform.isWindows) {
    await Process.run('chmod', ['+x', javaExecutable]);
  }
  settingsRepository.update(
    (s) => s
      ..jrePath = javaExecutable
      ..extensionServerPath = serverJar,
  );
}

Future<void> _prepareInstallDirectory(Directory installDir) async {
  if (await installDir.exists()) {
    await _deleteDirectoryWithRetry(installDir);
  }
  await installDir.create(recursive: true);
}

Future<void> _deleteDirectoryWithRetry(Directory directory) async {
  const retryCount = 5;
  for (var attempt = 0; attempt < retryCount; attempt++) {
    try {
      await directory.delete(recursive: true);
      break;
    } catch (_) {
      if (!Platform.isWindows || attempt == retryCount - 1) {
        rethrow;
      }
      await Future.delayed(Duration(milliseconds: 500 * (attempt + 1)));
    }
  }
}

Future<void> _extractArchive(File archiveFile, Directory installDir) async {
  final archivePath = archiveFile.path;
  final installPath = installDir.path;
  await Isolate.run(() async {
    final bytes = await File(archivePath).readAsBytes();
    final archive = ZipDecoder().decodeBytes(bytes);
    for (final file in archive.files) {
      final outputPath = path.normalize(path.join(installPath, file.name));
      if (!path.isWithin(installPath, outputPath) &&
          outputPath != installPath) {
        continue;
      }
      if (file.isFile) {
        final extractedFile = File(outputPath);
        await extractedFile.parent.create(recursive: true);
        await extractedFile.writeAsBytes(file.content as List<int>);
      } else {
        await Directory(outputPath).create(recursive: true);
      }
    }
  });
}

Future<String?> _findJavaExecutable(Directory root) async {
  final executableName = Platform.isWindows ? 'java.exe' : 'java';
  final preferredPath = path.join(
    root.path,
    'jre',
    'jre',
    'bin',
    executableName,
  );
  if (await File(preferredPath).exists()) {
    return preferredPath;
  }
  await for (final entity in root.list(recursive: true, followLinks: false)) {
    if (entity is File &&
        path.basename(entity.path).toLowerCase() == executableName) {
      return entity.path;
    }
  }
  return null;
}

Future<String?> _findServerJar(Directory root) async {
  await for (final entity in root.list(recursive: true, followLinks: false)) {
    final fileName = path.basename(entity.path);
    if (entity is File &&
        fileName.startsWith(extensionServerJarPrefix) &&
        fileName.endsWith('.jar')) {
      return entity.path;
    }
  }
  return null;
}
