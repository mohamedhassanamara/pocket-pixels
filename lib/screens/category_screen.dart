import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/screens/widgets/game_cards.dart';
import 'package:pocket_pixels/screens/widgets/pixel_scaffold.dart';

class CategoryScreen extends StatelessWidget {
  const CategoryScreen({required this.category, super.key});

  final GameCategory category;

  @override
  Widget build(BuildContext context) => PixelScaffold(
    title: category.label.toUpperCase(),
    accent: category.accent,
    body: GameCardGrid(category: category),
  );
}
