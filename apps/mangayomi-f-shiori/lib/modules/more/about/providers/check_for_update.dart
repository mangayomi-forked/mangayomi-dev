import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:mangayomi/utils/app_version.dart';
import 'package:mangayomi_core/repositories/settings_repository.dart';
import 'package:mangayomi_core/services/fetch_sources_list.dart';
import 'package:mangayomi_core/services/http/m_client.dart';
import 'package:mangayomi_core/utils/platform_utils.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
part 'check_for_update.g.dart';

@riverpod
class CheckForAppUpdates extends _$CheckForAppUpdates {
  @override
  bool build() {
    return settingsRepository.current.checkForAppUpdates ?? true;
  }

  void set(bool value) {
    state = value;
    settingsRepository.update((s) => s.checkForAppUpdates = value);
  }
}

/// A file of a release, and its size in bytes.
class UpdateAsset {
  final String url;
  final int size;

  const UpdateAsset(this.url, {this.size = 0});
}

/// A release newer than the running version.
class UpdateInfo {
  final String version;
  final String notes;
  final String pageUrl;
  final List<UpdateAsset> assets;
  final DateTime? publishedAt;

  /// Whether GitHub marks the release as a prerelease.
  final bool preRelease;

  const UpdateInfo({
    required this.version,
    required this.notes,
    required this.pageUrl,
    this.assets = const [],
    this.publishedAt,
    this.preRelease = false,
  });

  bool get isPreRelease => preRelease || version.contains('-');
}

/// The APK for this device: of its kind (TV or not), for the first of [abis]
/// it comes in, or any APK when none names one of them.
UpdateAsset? pickApk(
  List<UpdateAsset> assets,
  List<String> abis, {
  required bool tv,
}) {
  final apks = assets
      .where((asset) => asset.url.toLowerCase().endsWith('.apk'))
      .toList();
  final ofKind = apks
      .where((apk) => apk.url.toLowerCase().contains('android-tv') == tv)
      .toList();
  final candidates = ofKind.isNotEmpty ? ofKind : apks;
  for (final abi in abis) {
    for (final apk in candidates) {
      if (apk.url.toLowerCase().contains(abi.toLowerCase())) return apk;
    }
  }
  return candidates.firstOrNull;
}

/// Automatic update-check provider.
///
/// Respects the user's [checkForAppUpdatesProvider] preference.  Returns
/// [UpdateInfo] when a newer version exists and downloadable assets are ready,
/// `null` otherwise.
@riverpod
Future<UpdateInfo?> checkForUpdate(Ref ref) async {
  if (!ref.read(checkForAppUpdatesProvider)) return null;
  return _getUpdateIfAvailable(manual: false);
}

/// Compares the running version against the releases and picks an update
/// according to the channel the app is running on.
///
/// Automatic checks never offer a prerelease to a stable app. Manual checks
/// offer the newest release overall, prerelease included.
Future<UpdateInfo?> _getUpdateIfAvailable({required bool manual}) async {
  if (kDebugMode) {
    log('running version: $appVersion');
  }
  final releases = await _fetchReleases();
  final candidates = releases
      .where(
        (release) =>
            compareVersions(appVersion, release.version) < 0 &&
            _hasPlatformAssets(release.assets),
      )
      .toList();
  if (candidates.isEmpty) return null;

  if (manual) {
    return _newest(candidates);
  }

  final runningPreRelease = appVersion.contains('-');
  if (!runningPreRelease) {
    return _newest(
      candidates.where((release) => !release.isPreRelease).toList(),
    );
  }

  final stable = _newest(
    candidates.where((release) => !release.isPreRelease).toList(),
  );
  if (stable != null) return stable;
  return _newest(candidates.where((release) => release.isPreRelease).toList());
}

UpdateInfo? _newest(List<UpdateInfo> releases) {
  if (releases.isEmpty) return null;
  var newest = releases.first;
  for (final release in releases.skip(1)) {
    if (compareVersions(newest.version, release.version) < 0) {
      newest = release;
    }
  }
  return newest;
}

/// Validates that release assets for the current platform are present.
/// Avoids notifying users while CI build workflows are still running.
bool _hasPlatformAssets(List<UpdateAsset> assets) {
  if (assets.isEmpty) return false;

  final assetUrls = assets.map((asset) => asset.url.toLowerCase()).toList();

  if (Platform.isAndroid) {
    if (isTv) {
      return assetUrls.any(
        (url) => url.endsWith('.apk') && url.contains('android-tv'),
      );
    }
    return assetUrls.any(
      (url) => url.endsWith('.apk') && !url.contains('android-tv'),
    );
  } else if (Platform.isIOS) {
    return assetUrls.any((url) => url.endsWith('.ipa'));
  } else if (Platform.isMacOS) {
    return assetUrls.any((url) => url.endsWith('.dmg') || url.endsWith('.pkg'));
  } else if (Platform.isWindows) {
    return assetUrls.any(
      (url) =>
          url.endsWith('.exe') ||
          url.endsWith('.msix') ||
          (url.endsWith('.zip') && url.contains('windows')),
    );
  } else if (Platform.isLinux) {
    return assetUrls.any(
      (url) =>
          url.endsWith('.appimage') ||
          url.endsWith('.deb') ||
          url.endsWith('.rpm') ||
          (url.endsWith('.zip') && url.contains('linux')),
    );
  }
  return true;
}

/// Performs an update check unconditionally, ignoring the auto-update setting.
Future<UpdateInfo?> performManualUpdateCheck() =>
    _getUpdateIfAvailable(manual: true);

Future<List<UpdateInfo>> _fetchReleases() async {
  try {
    final http = MClient.init(reqcopyWith: {'useDartHttpClient': true});
    final res = await http.get(
      Uri.parse(
        'https://api.github.com/repos/mangayomi-forked/mangayomi-f-shiori/releases?per_page=30',
      ),
      headers: {'Accept': 'application/vnd.github.v3+json'},
    );
    if (res.statusCode != 200) {
      if (kDebugMode) {
        log('GitHub releases check failed with status: ${res.statusCode}');
      }
      return const [];
    }
    final decoded = jsonDecode(res.body);
    if (decoded is! List) return const [];

    final releases = <UpdateInfo>[];
    for (final item in decoded.whereType<Map<String, dynamic>>()) {
      if (item['draft'] == true) continue;
      final tagName =
          (item['tag_name'] as String?) ?? (item['name'] as String?) ?? '';
      final cleanVersion = tagName
          .trim()
          .replaceFirst(RegExp(r'^[vV]'), '')
          .split('+')
          .first;
      if (cleanVersion.isEmpty) continue;

      final body = (item['body'] as String?) ?? '';
      final htmlUrl = (item['html_url'] as String?) ?? '';
      final rawAssets = item['assets'] as List<dynamic>? ?? [];
      final assets = <UpdateAsset>[
        for (final asset in rawAssets.cast<Map<String, dynamic>>())
          if (asset['browser_download_url'] case final Object url)
            UpdateAsset('$url', size: (asset['size'] as num?)?.toInt() ?? 0),
      ];
      final isPreRelease =
          item['prerelease'] == true || cleanVersion.contains('-');

      releases.add(
        UpdateInfo(
          version: cleanVersion,
          notes: body,
          pageUrl: htmlUrl,
          assets: assets,
          publishedAt:
              DateTime.tryParse((item['published_at'] as String?) ?? '')
                  ?.toLocal(),
          preRelease: isPreRelease,
        ),
      );
    }
    return releases;
  } catch (e, st) {
    if (kDebugMode) {
      log('Error fetching releases: $e\n$st');
    }
    return const [];
  }
}
