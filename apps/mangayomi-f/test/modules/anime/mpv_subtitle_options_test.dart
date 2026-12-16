import 'package:flutter_test/flutter_test.dart';
import 'package:mangayomi_core/models/settings.dart';
import 'package:mangayomi/modules/anime/utils/mpv_subtitle_options.dart';

void main() {
  test('colours are written as #AARRGGBB', () {
    expect(toMpvColor(255, 255, 0, 16), '#FFFF0010');
    expect(toMpvColor(0, 0, 0, 0), '#00000000');
  });

  test('unset settings fall back to mpv\'s default style', () {
    // A row saved before these fields existed reads every one back as null,
    // and with the ASS override off the player leaves the look to mpv.
    final style = mpvSubtitleStyle(PlayerSubtitleSettings.fromJson({}));

    expect(style, {
      'sub-font-size': '55',
      'sub-bold': 'no',
      'sub-italic': 'no',
      'sub-color': '#FFFFFFFF',
      'sub-border-color': '#FF000000',
      'sub-back-color': '#00000000',
      'sub-ass-override': 'yes',
      'sub-ass-justify': 'no',
    });
  });

  test('overriding ASS styles also justifies them', () {
    final style = mpvSubtitleStyle(
      PlayerSubtitleSettings(overrideAssSubtitles: true),
    );

    expect(style['sub-ass-override'], 'force');
    expect(style['sub-ass-justify'], 'yes');
  });

  test('the initial options add the fixed layout to the style', () {
    final options = mpvInitialSubtitleOptions(PlayerSubtitleSettings());

    expect(options, containsPair('sub-border-size', '3'));
    expect(options, containsPair('sub-pos', '100'));
    expect(options, containsPair('sub-font-size', '55'));
  });
}
