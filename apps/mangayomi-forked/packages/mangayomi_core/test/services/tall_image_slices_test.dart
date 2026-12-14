import 'package:flutter_test/flutter_test.dart';
import 'package:mangayomi_core/services/reader/tall_image_slices.dart';

void main() {
  test('an image shorter than the minimum comes back whole', () {
    expect(tallImageSlices(100, 300), isEmpty);
    expect(tallImageSlices(0, 1000), isEmpty);
  });

  test('a tall image is cut into slices about two widths high', () {
    final slices = tallImageSlices(100, 800);
    expect(slices, hasLength(4));
    for (final slice in slices) {
      expect(slice.left, 0);
      expect(slice.width, 100);
      expect(slice.height, 200);
    }
    expect(slices.first.top, 0);
    expect(slices.last.bottom, 800);
  });

  test('the last slice takes what rounding left over', () {
    final slices = tallImageSlices(100, 1001);
    expect(slices.last.bottom, 1001);
    expect(slices[slices.length - 2].bottom, slices.last.top);
  });

  test('slices cover the image without gaps', () {
    final slices = tallImageSlices(37, 500);
    for (var i = 1; i < slices.length; i++) {
      expect(slices[i].top, slices[i - 1].bottom);
    }
    expect(slices.last.bottom, 500);
  });
}
