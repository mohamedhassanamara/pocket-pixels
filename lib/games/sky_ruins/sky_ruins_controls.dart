import 'dart:ui';

/// The three on-screen buttons and which fingers hold them. Several fingers
/// may be down at once, and a thumb can slide between left and right.
class SkyControls {
  static const Rect left = Rect.fromLTWH(2, 258, 44, 58);
  static const Rect right = Rect.fromLTWH(48, 258, 44, 58);
  static const Rect jump = Rect.fromLTWH(108, 258, 70, 58);

  static const none = 0;
  static const leftButton = 1;
  static const rightButton = 2;
  static const jumpButton = 3;

  final Map<int, int> _fingers = {};

  /// Which buttons are held, kept ready so the game loop only reads it.
  final List<bool> _held = List.filled(4, false);

  void _refresh() {
    for (var b = 0; b < _held.length; b++) {
      _held[b] = _fingers.containsValue(b);
    }
  }

  /// The button at [p]. A little slack around each one, split between
  /// neighbours, so a thumb does not need to look.
  static int hit(Offset p) {
    if (p.dy < left.top - 10) return none;
    if (p.dx < 47) return leftButton;
    if (p.dx < 98) return rightButton;
    if (p.dx >= 102) return jumpButton;
    return none;
  }

  /// Returns true when this touch starts a jump.
  bool down(int finger, Offset p) {
    final b = hit(p);
    _fingers[finger] = b;
    _refresh();
    return b == jumpButton;
  }

  void move(int finger, Offset p) {
    final was = _fingers[finger];
    if (was == null || was == jumpButton) return;
    final b = hit(p);
    if (b == jumpButton) return;
    _fingers[finger] = b;
    _refresh();
  }

  void up(int finger) {
    _fingers.remove(finger);
    _refresh();
  }

  void clear() {
    _fingers.clear();
    _refresh();
  }

  bool holds(int button) => _held[button];

  int get dir => (holds(rightButton) ? 1 : 0) - (holds(leftButton) ? 1 : 0);
}
