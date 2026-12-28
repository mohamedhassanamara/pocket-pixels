import 'package:flutter/widgets.dart';

/// Tells text below that the picture is mirrored, so it can turn itself back
/// and stay readable.
class ViewFlip extends InheritedWidget {
  const ViewFlip({required super.child, super.key, this.x = false, this.y = false});

  final bool x;
  final bool y;

  static ViewFlip? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<ViewFlip>();

  @override
  bool updateShouldNotify(ViewFlip old) => old.x != x || old.y != y;
}
