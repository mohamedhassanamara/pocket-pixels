import 'package:flutter_test/flutter_test.dart' as ft;

/// One of [of] parts of a slow test file. Files run side by side, tests in a
/// file do not, so a slow file is split: the body takes a [Part] and shadows
/// `test` with [test], and one small file per part calls it. Every test runs
/// in exactly one part.
class Part {
  Part(this.index, this.of);

  final int index;
  final int of;
  int _n = 0;

  void test(String name, dynamic Function() body) {
    if (_n++ % of == index) ft.test(name, body);
  }
}
