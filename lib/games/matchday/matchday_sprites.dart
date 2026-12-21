import 'package:pocket_pixels/core/pixel/sprite_atlas.dart';
import 'package:pocket_pixels/core/pixel/symbols.dart';
import 'package:pocket_pixels/games/matchday/matchday_teams.dart';

abstract final class MatchdaySprites {
  /// `x` is the kit colour, `e` the outline.
  static const Sprite _shield = [
    'oooooooooooo',
    'oxxxxxxxxxxo',
    'oxxxxxxxxxxo',
    'oxxxxxxxxxxo',
    'oxxxxxxxxxxo',
    'oxxxxxxxxxxo',
    'oxxxxxxxxxxo',
    'oxxxxxxxxxxo',
    'oxxxxxxxxxxo',
    'oxxxxxxxxxxo',
    '.oxxxxxxxxo.',
    '..oxxxxxxo..',
    '...oooooo...',
  ];

  /// Emblem of each team, as an index into [Symbols.masks].
  static const List<int> _emblems = [6, 2, 16, 5, 3, 14, 15, 4, 1, 17, 7, 8, 10, 11, 0, 9];

  /// 12x13 crests, in the order of [kTeams].
  static final List<Sprite> crests = [for (var i = 0; i < kTeams.length; i++) _crest(i)];

  static Sprite _crest(int team) {
    final t = kTeams[team];
    final kit = t.kit.toRadixString(16);
    final trim = t.trim.toRadixString(16);
    final outline = t.kit == 4 ? '3' : '4';
    final emblem = Symbols.masks[_emblems[team]];
    return [
      for (var y = 0; y < _shield.length; y++)
        [
          for (var x = 0; x < 12; x++)
            if (y >= 2 && y < 10 && x >= 2 && x < 10 && emblem[y - 2][x - 2] == '4')
              trim
            else
              switch (_shield[y][x]) {
                'o' => outline,
                'x' => kit,
                _ => '.',
              },
        ].join(),
    ];
  }

  static const Sprite icon = [
    '9999999999999999',
    '9444444444444449',
    '9499999449999949',
    '9499999449999949',
    '9499994444999949',
    '9499400440049949',
    '9494440000444949',
    '9444440000444449',
    '9444440000444449',
    '9494004444004949',
    '9499404444049949',
    '9499994004999949',
    '9499999449999949',
    '9499999449999949',
    '9444444444444449',
    '9999999999999999',
  ];

  static final List<Sprite> all = [...crests];
}
