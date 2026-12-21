import 'package:material_ui/material_ui.dart';

/// A non-scrolling grid whose row height follows the system text scale:
/// [fixed] dp of art and padding plus [text] dp of text at scale 1.
class CardGrid extends StatelessWidget {
  const CardGrid({required this.columns, required this.fixed, required this.text, required this.children, super.key});

  final int columns;
  final double fixed;
  final double text;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    // PixelText clamps at 1.5, so rows never need to grow past that.
    final scale = MediaQuery.textScalerOf(context).clamp(minScaleFactor: 1, maxScaleFactor: 1.5).scale(100) / 100;
    return GridView(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: columns,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        mainAxisExtent: fixed + text * scale,
      ),
      children: children,
    );
  }
}
