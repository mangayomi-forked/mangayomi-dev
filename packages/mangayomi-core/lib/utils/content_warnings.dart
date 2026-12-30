import 'package:mangayomi_core/models/source.dart';

/// Exact content warning levels an extension or source can declare.
const contentWarningSafe = 'safe';
const contentWarningMixed = 'mixed';
const contentWarningNsfw = 'nsfw';

const allContentWarningLevels = [
  contentWarningSafe,
  contentWarningMixed,
  contentWarningNsfw,
];

/// Normalizes a modern stored warning value (numeric Mihon/Aidoku rating,
/// level name or boolean) to one of [allContentWarningLevels].
String? normalizeContentWarningLevel(dynamic value) {
  if (value == null) return null;
  if (value is bool) return value ? contentWarningNsfw : contentWarningSafe;
  if (value is num) {
    if (value <= 1) return contentWarningSafe;
    if (value == 2) return contentWarningMixed;
    return contentWarningNsfw;
  }
  if (value is String) {
    switch (value.trim().toLowerCase()) {
      case 'safe':
      case '0':
      case '1':
        return contentWarningSafe;
      case 'mixed':
      case 'suggestive':
      case '2':
        return contentWarningMixed;
      case 'nsfw':
      case '18+':
      case 'adult':
      case '3':
        return contentWarningNsfw;
    }
  }
  return null;
}

/// Legacy `nsfw` flag values: any non-zero/true value is 18+, otherwise safe.
String? _legacyNsfwLevel(dynamic value) {
  if (value == null) return null;
  if (value is bool) return value ? contentWarningNsfw : contentWarningSafe;
  if (value is num) {
    return value != 0 ? contentWarningNsfw : contentWarningSafe;
  }
  if (value is String) {
    final clean = value.trim().toLowerCase();
    if (clean.isEmpty || clean == '0' || clean == 'false') {
      return contentWarningSafe;
    }
    if (clean == '1' || clean == 'true') return contentWarningNsfw;
    return normalizeContentWarningLevel(value);
  }
  return null;
}

/// Reads a store record's exact warning level, preferring the modern
/// `contentWarning`/`contentRating` value and falling back to the legacy
/// `nsfw` boolean/flag.
String contentWarningLevelFromStore({
  dynamic contentWarning,
  dynamic legacyNsfw,
}) {
  return normalizeContentWarningLevel(contentWarning) ??
      _legacyNsfwLevel(legacyNsfw) ??
      contentWarningSafe;
}

/// Numeric protobuf/store encoding: 1 = safe, 2 = mixed, 3 = 18+.
int contentWarningStoreCode({dynamic contentWarning, dynamic legacyNsfw}) {
  switch (contentWarningLevelFromStore(
    contentWarning: contentWarning,
    legacyNsfw: legacyNsfw,
  )) {
    case contentWarningMixed:
      return 2;
    case contentWarningNsfw:
      return 3;
    default:
      return 1;
  }
}

/// The warning level stored on [source], falling back to the old coarse
/// `isNsfw` flag for records saved before exact levels were kept.
String contentWarningLevelOf(Source source) {
  return normalizeContentWarningLevel(source.contentWarning) ??
      ((source.isNsfw ?? false) ? contentWarningNsfw : contentWarningSafe);
}

/// The warnings that may be shown. When the user has not edited the list,
/// the old NSFW switch decides: off means safe only, on means everything.
List<String> effectiveAllowedContentWarnings({
  List<String>? allowedContentWarnings,
  required bool showNSFW,
}) {
  if (allowedContentWarnings == null) {
    return showNSFW ? allContentWarningLevels : const [contentWarningSafe];
  }
  final selected = <String>{};
  for (final value in allowedContentWarnings) {
    final level = normalizeContentWarningLevel(value);
    if (level != null) selected.add(level);
  }
  return [
    for (final level in allContentWarningLevels)
      if (selected.contains(level)) level,
  ];
}

bool _isLevelAllowed(
  Source source,
  List<String>? allowedContentWarnings,
  bool showNSFW,
) {
  final allowed = effectiveAllowedContentWarnings(
    allowedContentWarnings: allowedContentWarnings,
    showNSFW: showNSFW,
  );
  return allowed.contains(contentWarningLevelOf(source));
}

/// Whether [source] may be shown in extension/source listings.
///
/// Installed entries are exempt only when the user has saved an explicit
/// warning list and "Also apply to installed extensions" is off; until then
/// the old NSFW filtering stays in place.
bool isSourceVisibleWithContentWarnings(
  Source source, {
  required bool showNSFW,
  List<String>? allowedContentWarnings,
  required bool applyToInstalled,
}) {
  if (!applyToInstalled &&
      allowedContentWarnings != null &&
      (source.isAdded ?? false)) {
    return true;
  }
  return _isLevelAllowed(source, allowedContentWarnings, showNSFW);
}

/// Whether [source] may be loaded/updated under the content warning filter.
///
/// With "Also apply to installed extensions" off, installed extensions keep
/// loading and updating regardless of their warning.
bool isSourceUpdateAllowedWithContentWarnings(
  Source source, {
  required bool showNSFW,
  List<String>? allowedContentWarnings,
  required bool applyToInstalled,
}) {
  if (!applyToInstalled && (source.isAdded ?? false)) return true;
  return _isLevelAllowed(source, allowedContentWarnings, showNSFW);
}
