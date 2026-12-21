import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/casino/casino_game.dart';
import 'package:pocket_pixels/casino/table_session.dart';
import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/lucky_wheel/lucky_wheel_logic.dart';
import 'package:pocket_pixels/games/lucky_wheel/lucky_wheel_painter.dart';
import 'package:pocket_pixels/games/lucky_wheel/lucky_wheel_view.dart';

class LuckyWheelGame extends CasinoGame {
  const LuckyWheelGame();

  @override
  String get id => 'lucky_wheel';
  @override
  String get title => 'Lucky Wheel';
  @override
  String get tagline => 'Pick a colour or a number and spin.';
  @override
  String get howToPlay =>
      'Pick a colour or a multiplier.\nThe white rim marks your segments.\nSpin and see where it stops.';
  @override
  Sprite get iconSprite => const [
    '......4444......',
    '.......44.......',
    '....55577777....',
    '...5555777777...',
    '..c55557777788..',
    '..cc5557777888..',
    '.cccc5577788888.',
    '.ccccc044088888.',
    '.ccccc044088888.',
    '.cccccaaabb8888.',
    '.ccccaaabbbb888.',
    '..ccaaaabbbbb8..',
    '..caaaaabbbbbb..',
    '...aaaaabbbbb...',
    '....aaaabbbb....',
    '................',
  ];
  @override
  List<TableMission> get tables => WheelTables.all;

  @override
  OddsInfo get odds {
    OddsRow row(WheelBet b) => OddsRow(b.color?.label ?? 'x${b.multiplier}', b.chance, b.paysText);
    return OddsInfo(
      sections: [
        OddsSection('COLOUR', [for (final b in WheelBet.colors) row(b)], rtp: WheelBet.colors.first.rtp(10)),
        OddsSection('MULTIPLIER', [
          for (final b in WheelBet.multipliers) row(b),
        ], rtp: WheelBet.multipliers.first.rtp(10)),
      ],
      note:
          'All ${Wheel.segments} segments are the same size and equally likely. '
          'The stop is drawn first, then the wheel is launched at the speed that ends there.',
    );
  }

  @override
  Widget buildLevel(BuildContext context, LevelConfig config, FinishCallback onFinish) =>
      LuckyWheelView(game: this, config: config, onFinish: onFinish);
}
