import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/audio_service.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/haptics/haptics.dart';
import 'package:pocket_pixels/core/pixel/palette.dart';
import 'package:pocket_pixels/core/pixel/pixel_text.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/core/pixel/sprite_view.dart';
import 'package:pocket_pixels/core/pixel/sprites.dart';

/// A square panel with a 1 px border.
class PixelPanel extends StatelessWidget {
  const PixelPanel({
    required this.child,
    super.key,
    this.color,
    this.border,
    this.padding = const EdgeInsets.all(12),
    this.shadow = false,
  });

  final Widget child;
  final Color? color;
  final Color? border;
  final EdgeInsetsGeometry padding;
  final bool shadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? pc(P.ink),
        border: Border.all(color: border ?? pc(P.slate), width: kPx),
        boxShadow: shadow
            ? [BoxShadow(color: pc(P.navy).withValues(alpha: 0.9), offset: const Offset(2 * kPx, 2 * kPx))]
            : null,
      ),
      child: child,
    );
  }
}

/// A chunky button with a 2 px drop shadow that sinks when pressed.
class PixelButton extends ConsumerStatefulWidget {
  const PixelButton({
    super.key,
    this.label,
    this.icon,
    this.child,
    this.onPressed,
    this.color,
    this.textColor,
    this.sfx = Sfx.tap,
    this.textSize = 8,
    this.expand = false,
    this.semanticLabel,
  });

  final String? label;
  final Sprite? icon;
  final Widget? child;
  final VoidCallback? onPressed;
  final Color? color;
  final Color? textColor;
  final Sfx? sfx;
  final double textSize;
  final bool expand;
  final String? semanticLabel;

  @override
  ConsumerState<PixelButton> createState() => _PixelButtonState();
}

class _PixelButtonState extends ConsumerState<PixelButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final fill = enabled ? (widget.color ?? pc(P.blue)) : pc(P.slate);
    final fg = widget.textColor ?? pc(P.white);
    final content =
        widget.child ??
        Row(
          mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.icon != null) SpriteView(widget.icon!, cell: 2.5),
            if (widget.icon != null && widget.label != null) const SizedBox(width: 8),
            if (widget.label != null)
              Flexible(
                child: PixelText(widget.label!, size: widget.textSize, color: fg, align: TextAlign.center),
              ),
          ],
        );
    const shadowOffset = 2 * kPx;
    final offset = _down ? shadowOffset : 0.0;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel ?? widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: () => setState(() => _down = false),
        onTapUp: enabled ? (_) => setState(() => _down = false) : null,
        onTap: enabled
            ? () {
                if (widget.sfx != null) ref.read(audioServiceProvider).play(widget.sfx!);
                ref.read(hapticsProvider).fire(Haptic.select);
                widget.onPressed!();
              }
            : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.only(right: shadowOffset, bottom: shadowOffset),
            child: Stack(
              // Fill tight parents (grids, stretch columns); otherwise hug the label.
              fit: StackFit.passthrough,
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  left: shadowOffset,
                  top: shadowOffset,
                  right: -shadowOffset,
                  bottom: -shadowOffset,
                  child: ColoredBox(color: pc(P.slate)),
                ),
                Transform.translate(
                  offset: Offset(offset, offset),
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 44 - shadowOffset, minHeight: 44 - shadowOffset),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: fill,
                      border: Border.all(
                        color: pc(P.white).withValues(alpha: enabled ? 0.9 : 0.3),
                        width: kPx,
                      ),
                    ),
                    child: Center(widthFactor: 1, heightFactor: 1, child: content),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A square icon-only button.
class PixelIconButton extends StatelessWidget {
  const PixelIconButton({
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
    super.key,
    this.color,
  });

  final Sprite icon;
  final VoidCallback? onPressed;
  final String semanticLabel;
  final Color? color;

  @override
  Widget build(BuildContext context) => PixelButton(
    onPressed: onPressed,
    color: color ?? pc(P.slate),
    semanticLabel: semanticLabel,
    child: SpriteView(icon, cell: 2.5),
  );
}

/// A segmented progress bar.
class PixelBar extends StatelessWidget {
  const PixelBar({required this.value, super.key, this.color, this.height = 12});

  final double value;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        color: pc(P.navy),
        border: Border.all(color: pc(P.slate), width: kPx),
      ),
      child: LayoutBuilder(
        builder: (context, c) {
          // Snap the fill to whole menu pixels.
          final w = (c.maxWidth * value.clamp(0.0, 1.0) / kPx).floor() * kPx;
          return Align(
            alignment: Alignment.centerLeft,
            child: Container(width: w, color: color ?? pc(P.green)),
          );
        },
      ),
    );
  }
}

/// Three stars, [earned] of them filled.
class StarRow extends StatelessWidget {
  const StarRow({required this.earned, super.key, this.cell = 2, this.max = 3});

  final int earned;
  final double cell;
  final int max;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < max; i++)
        Padding(
          padding: EdgeInsets.only(right: i == max - 1 ? 0 : cell),
          child: SpriteView(i < earned ? Sprites.star : Sprites.starEmpty, cell: cell),
        ),
    ],
  );
}

/// Shows a modal pixel dialog. Returns the value popped.
Future<T?> showPixelDialog<T>(
  BuildContext context, {
  required String title,
  required Widget body,
  required List<Widget> actions,
  bool dismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: dismissible,
    barrierLabel: title,
    barrierColor: pc(P.navy).withValues(alpha: 0.75),
    transitionDuration: Duration.zero,
    pageBuilder: (context, _, _) => Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Material(
            type: MaterialType.transparency,
            child: PixelPanel(
              shadow: true,
              border: pc(P.white),
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PixelText(title, size: 12, color: pc(P.yellow), align: TextAlign.center),
                  const SizedBox(height: 16),
                  body,
                  const SizedBox(height: 16),
                  Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 8, children: actions),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
