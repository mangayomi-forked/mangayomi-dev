import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:mangayomi_core/models/manga.dart';
import 'package:mangayomi_core/models/track.dart';
import 'package:mangayomi_core/models/track_search.dart';
import 'package:mangayomi/modules/tracker_library/tracker_item_card.dart';
import 'package:mangayomi/modules/widgets/bottom_text_widget.dart';
import 'package:mangayomi_core/utils/cached_network.dart';
import 'package:mangayomi_core/utils/constant.dart';
import 'package:mangayomi_core/utils/extensions/build_context_extensions.dart';

class TrackerLibraryImageCard extends StatelessWidget {
  final TrackSearch track;
  final ItemType itemType;
  final Track? libraryTrack;

  const TrackerLibraryImageCard({
    super.key,
    required this.track,
    required this.itemType,
    this.libraryTrack,
  });

  @override
  Widget build(BuildContext context) {
    // A local entry is a series already on the device: it opens there, with
    // nothing to add.
    final isLocal = track.syncId == TrackerProviders.local.syncId;
    final hasData = !isLocal && libraryTrack?.mangaId != null;
    return GestureDetector(
      onTap: () => isLocal
          ? context.push('/manga-reader/detail', extra: track.mediaId)
          : _showCard(context, libraryTrack?.mangaId),
      child: Padding(
        padding: const EdgeInsets.only(left: 10),
        child: Stack(
          children: [
            SizedBox(
              width: 110,
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: Stack(
                      children: [
                        cachedNetworkImage(
                          imageUrl: toImgUrl(track.coverUrl ?? ""),
                          width: 110,
                          height: 150,
                          fit: BoxFit.cover,
                        ),
                        Positioned(
                          top: 0,
                          right: 0,
                          child: Text.rich(
                            TextSpan(
                              style: TextStyle(
                                background: Paint()
                                  ..color = Theme.of(context)
                                      .scaffoldBackgroundColor
                                      .withValues(alpha: 0.75)
                                  ..strokeWidth = 20.0
                                  ..strokeJoin = StrokeJoin.round
                                  ..style = PaintingStyle.stroke,
                              ),
                              children: [
                                if (!isLocal)
                                  WidgetSpan(
                                    child: Icon(
                                      Icons.star,
                                      color: context.primaryColor,
                                    ),
                                  ),
                                TextSpan(
                                  text: isLocal
                                      ? _progress(track)
                                      : " ${track.score ?? "?"}",
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  BottomTextWidget(
                    fontSize: 12.0,
                    text: track.title!,
                    isLoading: true,
                    textColor: Theme.of(context).textTheme.bodyLarge!.color,
                    isComfortableGrid: true,
                  ),
                ],
              ),
            ),
            Container(
              width: 110,
              height: 150,
              color: hasData ? Colors.black.withValues(alpha: 0.7) : null,
            ),
            if (hasData)
              Positioned(
                top: 0,
                left: 0,
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.collections_bookmark,
                    color: context.primaryColor,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showCard(BuildContext context, int? mangaId) {
    showDialog(
      context: context,
      builder: (context) =>
          TrackerItemCard(track: track, itemType: itemType, mangaId: mangaId),
    );
  }
}

/// How far a local entry has got: the count read, over the total when known.
String _progress(TrackSearch track) {
  final read = track.lastChapterRead ?? 0;
  final total = track.totalChapter ?? 0;
  return total > 0 ? '$read/$total' : '$read';
}
