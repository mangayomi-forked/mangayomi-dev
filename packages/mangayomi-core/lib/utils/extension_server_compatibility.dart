/// Version compatibility checks for M-Extension-Server releases.
///
/// App releases declare the engine versions they accept with a constraint such
/// as `^1.0.9.4`. Engine versions may have four numeric segments and tags may
/// carry a leading `v` or a suffix such as `-rc1`.
library;

final _versionPattern = RegExp(r'[vV]?(\d+(?:\.\d+)*)');

/// Extracts the leading numeric dotted version from [value], or `null`.
List<int>? parseExtensionServerVersion(String value) {
  final match = _versionPattern.firstMatch(value.trim());
  if (match == null) return null;
  final parts = match.group(1)!.split('.').map(int.tryParse).toList();
  if (parts.any((part) => part == null)) return null;
  return parts.cast<int>();
}

int _compareVersions(List<int> a, List<int> b) {
  final length = a.length > b.length ? a.length : b.length;
  for (var i = 0; i < length; i++) {
    final left = i < a.length ? a[i] : 0;
    final right = i < b.length ? b[i] : 0;
    if (left != right) return left.compareTo(right);
  }
  return 0;
}

/// Whether [version] satisfies [constraint].
///
/// Supported constraints:
/// - `^x.y.z.w` (four segments, as engine versions use): at least the
///   referenced version and below the next third-segment release, so
///   `^1.0.9.4` accepts `1.0.9.4` and newer `1.0.9.x` but not `1.0.10.0`.
/// - `^x.y.z` (three segments): standard caret, below `(major + 1).0.0`
///   for major > 0, below `0.(minor + 1).0` for `0.minor.patch` with
///   minor > 0, and below `0.0.(patch + 1)` for `0.0.patch`.
/// - `>=x.y.z`: at least the referenced version.
/// - `x.y.z`: exact version (missing trailing segments count as zero).
///
/// Unparseable versions or constraints never match.
bool isExtensionServerVersionCompatible(String version, String constraint) {
  final parsedVersion = parseExtensionServerVersion(version);
  if (parsedVersion == null) return false;
  final trimmed = constraint.trim();
  if (trimmed.isEmpty) return false;

  if (trimmed.startsWith('^')) {
    final base = parseExtensionServerVersion(trimmed.substring(1));
    if (base == null) return false;
    if (_compareVersions(parsedVersion, base) < 0) return false;
    final major = base.isNotEmpty ? base[0] : 0;
    final minor = base.length > 1 ? base[1] : 0;
    final patch = base.length > 2 ? base[2] : 0;
    final List<int> upper;
    if (base.length >= 4) {
      upper = [major, minor, patch + 1];
    } else if (major > 0) {
      upper = [major + 1];
    } else if (minor > 0) {
      upper = [0, minor + 1];
    } else {
      upper = [0, 0, patch + 1];
    }
    return _compareVersions(parsedVersion, upper) < 0;
  }

  if (trimmed.startsWith('>=')) {
    final base = parseExtensionServerVersion(trimmed.substring(2));
    if (base == null) return false;
    return _compareVersions(parsedVersion, base) >= 0;
  }

  final exact = parseExtensionServerVersion(trimmed);
  if (exact == null) return false;
  return _compareVersions(parsedVersion, exact) == 0;
}
