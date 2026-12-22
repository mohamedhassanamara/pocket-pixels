import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/odd_one_out/odd_one_out_view.dart';

class OddOneOutGame extends MiniGame {
  const OddOneOutGame();

  @override
  String get id => 'odd_one_out';
  @override
  String get title => 'Odd One Out';
  @override
  String get tagline => 'Spot the picture that is not the same.';
  @override
  String get howToPlay =>
      'One picture is a little different.\nTap it to go to the next board.\nWrong taps cost 5 seconds.';
  @override
  GameCategory get category => GameCategory.focus;
  @override
  Sprite get iconSprite => const [
    '................',
    '.222222..222222.',
    '.2.66.2..2.66.2.',
    '.266662..266662.',
    '.266662..266662.',
    '.2.66.2..2.66.2.',
    '.222222..222222.',
    '................',
    '................',
    '.222222..777777.',
    '.2.66.2..7.aa.7.',
    '.266662..7aaaa7.',
    '.266662..7aaaa7.',
    '.2.66.2..7.aa.7.',
    '.222222..777777.',
    '................',
  ];

  @override
  List<LevelModifier> get modifiers => const [
    LevelModifier.swift,
    LevelModifier.marathon,
    LevelModifier.sway,
    LevelModifier.fog,
    LevelModifier.sharp,
  ];
  @override
  String modifierText(LevelModifier m) => switch (m) {
    LevelModifier.swift => 'Less time for two and three stars',
    LevelModifier.marathon => 'Two more boards',
    _ => m.text,
  };

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      OddOneOutView(config: config, onFinish: onFinish);
}
