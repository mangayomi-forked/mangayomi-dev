import 'package:external_path/external_path.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;

/// Opens the native directory picker and returns the chosen directory as a
/// filesystem path, or null when the user cancelled.
///
/// [FilePicker.pickDirectory] answers with a `content://` tree URI on Android,
/// which has no `dart:io` path; there the tree document id is mapped to the
/// volume path, matching what the old path API returned.
Future<String?> pickDirectoryPath({
  String? dialogTitle,
  String? initialDirectory,
  LinuxOptions linuxOptions = const LinuxOptions(),
}) async {
  final uri = await FilePicker.pickDirectory(
    dialogTitle: dialogTitle,
    initialDirectory: initialDirectory,
    linuxOptions: linuxOptions,
  );
  if (uri == null) return null;
  if (uri.scheme == 'content') return _androidTreeUriPath(uri);
  return uri.toFilePath();
}

Future<String?> _androidTreeUriPath(Uri uri) async {
  final segments = uri.pathSegments;
  final treeIndex = segments.indexOf('tree');
  if (treeIndex < 0 || treeIndex + 1 >= segments.length) return null;
  final documentId = segments[treeIndex + 1];
  if (documentId == 'downloads') {
    return ExternalPath.getExternalStoragePublicDirectory(
      ExternalPath.DIRECTORY_DOWNLOAD,
    );
  }
  if (documentId.startsWith('raw:')) return documentId.substring(4);
  final colon = documentId.indexOf(':');
  if (colon < 0) {
    return p.join(await _externalStorageRoot(), documentId);
  }
  final volumeId = documentId.substring(0, colon);
  final documentPath = documentId.substring(colon + 1);
  if (volumeId.toLowerCase() == 'primary') {
    final root = await _externalStorageRoot();
    return documentPath.isEmpty ? root : p.join(root, documentPath);
  }
  if (documentPath.isEmpty) return p.join('/storage', volumeId);
  return p.join('/storage', volumeId, documentPath);
}

Future<String> _externalStorageRoot() async {
  final dirs = await ExternalPath.getExternalStorageDirectories() ?? const [];
  for (final dir in dirs) {
    if (p.basename(dir) == '0' || dir.endsWith('/emulated/0')) return dir;
  }
  if (dirs.isNotEmpty) return dirs.first;
  return '/storage/emulated/0';
}
