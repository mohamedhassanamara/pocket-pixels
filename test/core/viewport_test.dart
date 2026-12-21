import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:pocket_pixels/core/pixel/pixel_viewport.dart';

void main() {
  test('art pixels always cover whole device pixels and fill small phones', () {
    for (final (size, dpr) in [
      (const Size(375, 585), 2.0),
      (const Size(360, 554), 3.0),
      (const Size(390, 700), 3.0),
      (const Size(412, 760), 2.625),
      (const Size(820, 1100), 2.0),
    ]) {
      final s = PixelViewport.scaleFor(size, kGameSize, dpr);
      expect(s * dpr, closeTo((s * dpr).roundToDouble(), 1e-6));
      expect(kGameSize.width * s, lessThanOrEqualTo(size.width));
      expect(kGameSize.height * s, lessThanOrEqualTo(size.height));
      expect(s, greaterThanOrEqualTo(1.5), reason: '$size');
    }
  });
}
