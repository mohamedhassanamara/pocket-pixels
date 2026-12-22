import 'package:flutter_test/flutter_test.dart';

import 'gem_swap_test.dart' show expectWinnable;

// Split in four files so the parts run side by side.
void main() {
  test('a sensible player clears most tries of every level, part 3', () => expectWinnable(2, 4));
}
