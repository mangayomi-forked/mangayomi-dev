import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A genre for [MangaHomeScreen] to open on, set by a title's genre chip.
///
/// Read on the way in and [clear]ed after that frame, so a request steers only
/// the one visit it was made for and an ordinary trip to a source still opens
/// where it always did. The clear has to wait: Riverpod counts initState as
/// part of the build and refuses a write there.
class MangaHomeGenre extends Notifier<String?> {
  @override
  String? build() => null;

  void request(String genre) => state = genre;

  void clear() {
    if (state != null) state = null;
  }
}

final mangaHomeGenreProvider = NotifierProvider<MangaHomeGenre, String?>(
  MangaHomeGenre.new,
);
