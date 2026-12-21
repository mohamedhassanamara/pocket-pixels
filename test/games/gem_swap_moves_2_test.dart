import 'package:flutter_test/flutter_test.dart';

import 'gem_swap_test.dart' show expectWinnable;

// Split in two files so the halves run side by side.
void main() {
  test('a sensible player clears levels 19 to 30 most of the time', () => expectWinnable(18, 30));
}
