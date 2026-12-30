import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mangayomi_core/models/manga.dart';
import 'package:mangayomi_core/providers/browse_preferences_providers.dart';
import 'package:mangayomi_core/utils/description_images.dart';
import 'package:mangayomi_core/utils/headers.dart';
import 'package:shiori/shiori.dart';

/// Renders the images embedded in a manga description when the preference is
/// on and the description actually has usable image URLs. Otherwise it
/// collapses to nothing, leaving the description rendering untouched.
class DescriptionImages extends ConsumerWidget {
  const DescriptionImages({
    super.key,
    required this.manga,
    this.horizontal = false,
    this.maxImageHeight = 260,
  });

  final Manga manga;
  final bool horizontal;
  final double maxImageHeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(showImagesInDescriptionsStateProvider)) {
      return const SizedBox.shrink();
    }
    final description = manga.description;
    if (description == null || description.trim().isEmpty) {
      return const SizedBox.shrink();
    }
    final urls = extractDescriptionImageUrls(
      description,
      baseUrl: mangaDescriptionBaseUrl(manga),
    );
    if (urls.isEmpty) return const SizedBox.shrink();

    final headers = _headers(ref);
    if (horizontal) {
      return Padding(
        padding: const EdgeInsets.only(top: ShioriSpace.s8),
        child: SizedBox(
          height: maxImageHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: urls.length,
            separatorBuilder: (context, index) =>
                const SizedBox(width: ShioriSpace.s8),
            itemBuilder: (context, index) => _DescriptionImage(
              url: urls[index],
              headers: headers,
              maxHeight: maxImageHeight,
              horizontal: true,
              borderRadius: BorderRadius.circular(ShioriShape.card),
            ),
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: ShioriSpace.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < urls.length; i++) ...[
            if (i > 0) const SizedBox(height: ShioriSpace.s8),
            _DescriptionImage(
              url: urls[i],
              headers: headers,
              maxHeight: maxImageHeight,
              borderRadius: BorderRadius.circular(ShioriShape.card),
            ),
          ],
        ],
      ),
    );
  }

  Map<String, String> _headers(WidgetRef ref) {
    if (manga.isLocalArchive ?? false) return const {};
    final source = manga.source;
    final lang = manga.lang;
    if (source == null || source.isEmpty || lang == null || lang.isEmpty) {
      return const {};
    }
    return ref.watch(
      headersProvider(source: source, lang: lang, sourceId: manga.sourceId),
    );
  }
}

class _DescriptionImage extends StatelessWidget {
  const _DescriptionImage({
    required this.url,
    required this.headers,
    required this.maxHeight,
    required this.borderRadius,
    this.horizontal = false,
  });

  final String url;
  final Map<String, String> headers;
  final double maxHeight;
  final BorderRadius borderRadius;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Image.network(
          url,
          headers: headers.isEmpty ? null : headers,
          width: horizontal ? null : double.infinity,
          height: horizontal ? maxHeight : null,
          fit: BoxFit.contain,
          alignment: Alignment.centerLeft,
          loadingBuilder: (context, child, progress) {
            if (progress == null) return child;
            return SizedBox(
              width: horizontal ? maxHeight : null,
              height: horizontal ? maxHeight : 96,
              child: Center(
                child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: context.shiori.color.accentInk,
                  ),
                ),
              ),
            );
          },
          errorBuilder: (context, error, stackTrace) => const SizedBox.shrink(),
        ),
      ),
    );
  }
}
