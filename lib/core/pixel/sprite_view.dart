import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';

/// Shows a [Sprite] with each cell drawn as [cell] x [cell] logical pixels.
class SpriteView extends StatelessWidget {
  const SpriteView(this.sprite, {super.key, this.cell = kDefaultCell, this.opacity = 1});

  static const double kDefaultCell = 3;

  final Sprite sprite;
  final double cell;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: sprite.spriteWidth * cell,
      height: sprite.spriteHeight * cell,
      child: CustomPaint(painter: _SpritePainter(sprite, cell, opacity)),
    );
  }
}

class _SpritePainter extends CustomPainter {
  _SpritePainter(this.sprite, this.cell, this.opacity);

  final Sprite sprite;
  final double cell;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..filterQuality = FilterQuality.none
      ..isAntiAlias = false
      ..color = Color.fromRGBO(0, 0, 0, opacity);
    SpriteAtlas.instance.draw(canvas, sprite, 0, 0, scale: cell, paint: paint);
  }

  @override
  bool shouldRepaint(_SpritePainter old) =>
      !identical(old.sprite, sprite) || old.cell != cell || old.opacity != opacity;
}

/// Cycles through [frames] every [frameMs] milliseconds.
class AnimatedSprite extends StatefulWidget {
  const AnimatedSprite({
    required this.frames,
    super.key,
    this.cell = SpriteView.kDefaultCell,
    this.frameMs = 300,
    this.animate = true,
  });

  final List<Sprite> frames;
  final double cell;
  final int frameMs;
  final bool animate;

  @override
  State<AnimatedSprite> createState() => _AnimatedSpriteState();
}

class _AnimatedSpriteState extends State<AnimatedSprite> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.frameMs * widget.frames.length),
  );

  @override
  void initState() {
    super.initState();
    if (widget.animate && widget.frames.length > 1) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final i = (_c.value * widget.frames.length).floor() % widget.frames.length;
        return SpriteView(widget.frames[i], cell: widget.cell);
      },
    );
  }
}
