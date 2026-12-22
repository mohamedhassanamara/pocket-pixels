import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/room_shift/room_shift_sprites.dart';
import 'package:pocket_pixels/games/room_shift/room_shift_view.dart';

class RoomShiftGame extends MiniGame {
  const RoomShiftGame();

  @override
  String get id => 'room_shift';
  @override
  String get title => 'Room Shift';
  @override
  String get tagline => 'Lights out! What changed in the room?';
  @override
  String get howToPlay =>
      'Look at the room, then the lights go out.\nTap what moved, swapped or vanished.\n'
      'If a thing is gone, tap its empty place.';
  @override
  GameCategory get category => GameCategory.memory;
  @override
  Sprite get iconSprite => const [
    'cccccccccccccccc',
    'cccccccccccccccc',
    'cc77777cc4444ccc',
    'cc7bbb7cc4..4ccc',
    'cc7b8b7cc4444ccc',
    'cc77777ccccccccc',
    'cccccccccccccccc',
    'cccccccccccc8c8c',
    '4444444444448884',
    'ff5ffffffff888ff',
    'ff5ffff444ff8fff',
    'ff5ffff4f4f666ff',
    'ff5555ffff4666ff',
    'ff5ff5fff4ffffff',
    'ff5ff5ffffffffff',
    'fffffffff4ffffff',
  ];
  @override
  List<Sprite> get sprites => RoomSprites.all;

  @override
  List<LevelModifier> get modifiers => const [
    LevelModifier.swift,
    LevelModifier.decoys,
    LevelModifier.marathon,
    LevelModifier.sharp,
    LevelModifier.negative,
  ];
  @override
  String modifierText(LevelModifier m) => switch (m) {
    LevelModifier.swift => 'The lights go out sooner',
    LevelModifier.decoys => 'Three more things in the room',
    LevelModifier.marathon => 'One more room',
    _ => m.text,
  };

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      RoomShiftView(config: config, onFinish: onFinish);
}
