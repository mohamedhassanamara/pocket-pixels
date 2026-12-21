import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/rune_gate/rune_gate_sprites.dart';
import 'package:pocket_pixels/games/rune_gate/rune_gate_view.dart';

class RuneGateGame extends MiniGame {
  const RuneGateGame();

  @override
  String get id => 'rune_gate';
  @override
  String get title => 'Rune Gate';
  @override
  String get tagline => 'Push stones, bend light, open doors.';
  @override
  String get howToPlay =>
      'Swipe or use the pad to reach the gate.\n'
      'Push stones onto plates. Bump levers and mirrors.\n'
      'Undo and restart are free.';
  @override
  GameCategory get category => GameCategory.adventure;
  @override
  Sprite get iconSprite => const [
    '....33333333....',
    '..33cccccccc33..',
    '.33cc222222cc33.',
    '.3cc22222222cc3.',
    '33c2224444222c33',
    '3cc2247777422cc3',
    '3c222477774222c3',
    '3c222477774222c3',
    '3c222247742222c3',
    '3c222247742222c3',
    '3c222477774222c3',
    '3c222477774222c3',
    '3c222444444222c3',
    '3c222222222222c3',
    '3c222222222222c3',
    '3333333333333333',
  ];
  @override
  List<Sprite> get sprites => RuneSprites.all;

  static const _notes = {
    0: 'A stone on a plate keeps its door open.',
    3: 'Walk into a lever to flip it.',
    4: 'Some doors start open and shut when their lever flips. Match the marks.',
    6: 'Light has to reach the crystal. Bump the round mirror to turn it.',
    8: 'Light needs open doors too.',
    11: 'Square mirrors do not turn, but they slide.',
    15: 'A door never shuts on you or on a stone.',
  };

  @override
  String? preLevelNote(LevelConfig config) => config.mission == null ? _notes[config.levelIndex] : null;

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      RuneGateView(config: config, onFinish: onFinish);
}
