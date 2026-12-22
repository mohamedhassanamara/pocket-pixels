import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_sim.dart';

class Choice {
  const Choice(this.label, this.pick, {this.note = '', this.text = '', this.open = true});

  final String label;

  /// Price or cost, on the right.
  final String note;

  /// A line about it.
  final String text;
  final bool open;
  final void Function() pick;
}

/// A list to choose from with the pad or by tapping.
class SagaMenu {
  SagaMenu(this.title, this.items, {this.back, this.index = 0});

  final String title;
  final List<Choice> items;
  final void Function()? back;
  int index;
  int _wait = 0;
  int _y = 1;
  int age = 0;

  static const int shown = 5;
  static const double top = 176;
  static const double row = 11;

  /// First visible row.
  int get first => index < shown ? 0 : index - shown + 1;

  /// Handles one step of input. Returns the sound to make.
  Sfx? step(StagePad pad) {
    age++;
    final y = pad.y.sign.toInt();
    if (y != _y) {
      _y = y;
      _wait = 0;
    }
    if (y != 0 && _wait-- <= 0) {
      _wait = 14;
      index = (index + y) % items.length;
      return Sfx.tick;
    }
    for (final t in pad.taps) {
      final i = ((t.dy - top - 12) / row).floor() + first;
      if (t.dy < top + 12 || i >= items.length || i >= first + shown) continue;
      index = i;
      return _take();
    }
    if (age < 6) return null;
    if (pad.aDown) return _take();
    if (pad.bDown && back != null) {
      back!();
      return Sfx.whoosh;
    }
    return null;
  }

  Sfx _take() {
    final c = items[index];
    if (!c.open) return Sfx.bump;
    c.pick();
    return Sfx.select;
  }

  /// For the tests: picks by name.
  bool choose(String label) {
    final i = items.indexWhere((c) => c.label == label && c.open);
    if (i < 0) return false;
    index = i;
    items[i].pick();
    return true;
  }
}
