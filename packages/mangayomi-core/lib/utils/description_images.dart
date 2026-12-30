import 'package:html/parser.dart' as html_parser;
import 'package:mangayomi_core/models/manga.dart';
import 'package:mangayomi_core/repositories/source_repository.dart';
import 'package:mangayomi_core/utils/utils.dart';

/// Image URLs embedded in an HTML description, resolved and ready to load.
///
/// Relative and protocol-relative sources are resolved against [baseUrl].
/// An image whose source cannot be resolved to an http(s) URL is skipped.
/// Invalid or image-free HTML yields an empty list.
List<String> extractDescriptionImageUrls(
  String? description, {
  String? baseUrl,
}) {
  if (description == null || description.trim().isEmpty) return const [];
  final base = _absoluteBaseUrl(baseUrl);
  final urls = <String>[];
  try {
    final fragment = html_parser.parseFragment(description);
    for (final image in fragment.querySelectorAll('img')) {
      final source = _imageSource(image.attributes);
      final resolved = _resolveImageUrl(source, base);
      if (resolved != null && !urls.contains(resolved)) {
        urls.add(resolved);
      }
    }
  } catch (_) {
    return const [];
  }
  return urls;
}

/// The base URL for resolving images in [manga]'s description: the entry's
/// source base URL when available, else the absolute link of the entry itself.
/// Null when neither is a usable URL.
String? mangaDescriptionBaseUrl(Manga manga) {
  try {
    if (manga.sourceId != null) {
      final base = sourceRepository.getById(manga.sourceId!)?.baseUrl?.trim();
      if (base != null && base.isNotEmpty) return base;
    }
  } catch (_) {
    // The source table may not be readable; try the named lookup below.
  }
  try {
    final name = manga.source;
    final lang = manga.lang;
    if (name != null && name.isNotEmpty && lang != null && lang.isNotEmpty) {
      final base = getSource(
        lang,
        name,
        manga.sourceId,
        installedOnly: true,
      )?.baseUrl?.trim();
      if (base != null && base.isNotEmpty) return base;
    }
  } catch (_) {
    // No source row for this entry; fall back to the entry link.
  }
  final link = manga.link?.trim();
  if (link != null && link.isNotEmpty) {
    final withScheme = link.startsWith('//') ? 'https:$link' : link;
    final uri = Uri.tryParse(withScheme);
    if (uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty) {
      return withScheme;
    }
  }
  return null;
}

String? _imageSource(Map<Object, String> attributes) {
  for (final key in const [
    'src',
    'data-src',
    'data-original',
    'data-lazy-src',
  ]) {
    final value = attributes[key]?.trim();
    if (value != null && value.isNotEmpty && !value.startsWith('data:')) {
      return value;
    }
  }
  final srcset = attributes['srcset']?.trim();
  if (srcset != null && srcset.isNotEmpty) {
    final first = srcset.split(',').first.trim().split(RegExp(r'\s+')).first;
    if (first.isNotEmpty && !first.startsWith('data:')) return first;
  }
  return null;
}

String? _absoluteBaseUrl(String? baseUrl) {
  final value = baseUrl?.trim();
  if (value == null || value.isEmpty) return null;
  final withScheme = value.startsWith('//')
      ? 'https:$value'
      : value.contains('://')
      ? value
      : 'https://$value';
  final uri = Uri.tryParse(withScheme);
  if (uri == null || uri.host.isEmpty) return null;
  return withScheme;
}

String? _resolveImageUrl(String? raw, String? base) {
  final value = raw?.trim();
  if (value == null || value.isEmpty) return null;
  if (value.startsWith('//')) {
    if (base == null) return null;
    final baseUri = Uri.tryParse(base);
    if (baseUri == null || baseUri.scheme.isEmpty) return null;
    return _asHttpUrl(baseUri.resolve(value));
  }
  final parsed = Uri.tryParse(value);
  if (parsed != null &&
      parsed.hasScheme &&
      (parsed.scheme == 'http' || parsed.scheme == 'https')) {
    return _asHttpUrl(parsed);
  }
  if (base == null) return null;
  return _asHttpUrl(Uri.tryParse(base)?.resolve(value));
}

String? _asHttpUrl(Uri? uri) {
  if (uri == null) return null;
  if (uri.scheme != 'http' && uri.scheme != 'https') return null;
  if (uri.host.isEmpty) return null;
  return uri.toString();
}
