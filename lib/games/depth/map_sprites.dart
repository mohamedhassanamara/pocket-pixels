import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_contract.dart';

/// Things that stand beside the path on the World map. Drawn in greys and
/// recoloured with the accent of the World.
abstract final class MapSprites {
  static const Sprite lily = ['..444...', '.44444..', '444.4444', '44...444', '.4444444', '..44444.'];
  static const Sprite stone = ['........', '..3333..', '.344333.', '33433333', '33333332', '.222222.'];
  static const Sprite reed = ['.4...4..', '.4...4..', '44..44..', '.3...3.4', '.3.4.3.4', '.3.3.3.3', '.3.3.3.3'];
  static const Sprite target = ['..4444..', '.4....4.', '4..44..4', '4.4444.4', '4..44..4', '.4....4.', '..4444..'];
  static const Sprite bulb = ['..444...', '.44444..', '.44444..', '.44444..', '..444...', '..333...', '..333...'];
  static const Sprite arrow = ['...4....', '..444...', '.44444..', '...3....', '...3....', '...3....', '..333...'];
  static const Sprite frame = ['33333333', '3444..43', '344...43', '34.4..43', '3.444.43', '34444443', '33333333'];
  static const Sprite book = ['.444444.', '44444443', '43333343', '44444443', '44444443', '.3333333'];
  static const Sprite key = ['.444....', '4...4...', '4...4444', '4...4.4.', '.444..4.'];
  static const Sprite block = ['44444444', '43333334', '43444434', '43433434', '43444434', '43333334', '44444444'];
  static const Sprite cog = ['..4.4...', '.44444..', '444.444.', '.4...4..', '444.444.', '.44444..', '..4.4...'];
  static const Sprite flag = ['4444....', '444444..', '4444....', '3.......', '3.......', '3.......', '333.....'];

  static const List<Sprite> all = [lily, stone, reed, target, bulb, arrow, frame, book, key, block, cog, flag];

  static List<Sprite> of(GameCategory c) => switch (c) {
    GameCategory.calm => const [lily, stone, reed],
    GameCategory.focus => const [target, bulb, arrow],
    GameCategory.memory => const [frame, book, key],
    _ => const [block, cog, flag],
  };
}
