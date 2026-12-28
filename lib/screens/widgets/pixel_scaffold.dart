import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';

/// Standard menu page: back button, title bar, scrolling body.
class PixelScaffold extends StatelessWidget {
  const PixelScaffold({
    required this.title,
    required this.body,
    super.key,
    this.accent,
    this.actions = const [],
    this.scroll = true,
    this.padding = const EdgeInsets.all(16),
  });

  final String title;
  final Widget body;
  final Color? accent;
  final List<Widget> actions;
  final bool scroll;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final content = Center(
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 640), child: body),
    );
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
              decoration: BoxDecoration(
                color: pc(P.ink),
                border: Border(
                  bottom: BorderSide(color: accent ?? pc(P.slate), width: kPx),
                ),
              ),
              child: Row(
                children: [
                  PixelIconButton(
                    icon: Sprites.back,
                    semanticLabel: 'Back',
                    onPressed: () => context.canPop() ? context.pop() : context.go('/'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: PixelText(title, size: 12, color: accent ?? pc(P.white), maxLines: 1)),
                  ...actions,
                ],
              ),
            ),
            Expanded(
              child: scroll
                  ? SingleChildScrollView(padding: padding, child: content)
                  : Padding(padding: padding, child: content),
            ),
          ],
        ),
      ),
    );
  }
}

/// A small heading used between sections.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: PixelText(text, size: 10, color: color ?? pc(P.grey)),
  );
}
