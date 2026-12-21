import 'package:pocket_pixels/core/pixel/palette.dart';

class ChipSkin {
  const ChipSkin(this.id, this.name, this.main, this.edge);

  final String id;
  final String name;

  /// Palette indices of the face and the rim marks.
  final int main;
  final int edge;
}

class CasinoFrame {
  const CasinoFrame(this.id, this.name, this.color);

  final String id;
  final String name;
  final int color;
}

/// Cosmetics for finishing tables: a chip skin at table 3 and a HUD frame at
/// table 6 of each game. They are never sold.
abstract final class CasinoRewards {
  static const chips = [
    ChipSkin('chip_classic', 'Classic', P.red, P.white),
    ChipSkin('chip_cherry', 'Cherry', P.pink, P.red),
    ChipSkin('chip_comet', 'Comet', P.blue, P.yellow),
    ChipSkin('chip_meadow', 'Meadow', P.green, P.forest),
    ChipSkin('chip_wheel', 'Pinwheel', P.orange, P.teal),
    ChipSkin('chip_peg', 'Peg', P.lilac, P.white),
    ChipSkin('chip_mint', 'Mint', P.teal, P.sand),
    ChipSkin('chip_ivory', 'Ivory', P.white, P.red),
    ChipSkin('chip_turf', 'Turf', P.forest, P.white),
  ];

  static const frames = [
    CasinoFrame('frame_cherry', 'Cherry', P.red),
    CasinoFrame('frame_comet', 'Comet', P.blue),
    CasinoFrame('frame_meadow', 'Meadow', P.green),
    CasinoFrame('frame_wheel', 'Pinwheel', P.orange),
    CasinoFrame('frame_peg', 'Peg', P.lilac),
    CasinoFrame('frame_mint', 'Sandstone', P.sand),
    CasinoFrame('frame_ivory', 'Ivory', P.white),
    CasinoFrame('frame_turf', 'Turf', P.forest),
  ];

  static const _byGame = {
    'pixel_slots': 0,
    'mega_reels': 1,
    'pixel_derby': 2,
    'lucky_wheel': 3,
    'plinko_drop': 4,
    'scratch_win': 5,
    'dice_duel': 6,
    'matchday': 7,
  };

  static ChipSkin chip(String id) => chips.firstWhere((c) => c.id == id, orElse: () => chips.first);

  /// The cosmetic id for finishing table [index] of [gameId], if any.
  static String? rewardFor(String gameId, int index) {
    final i = _byGame[gameId];
    if (i == null) return null;
    return switch (index) {
      2 => chips[i + 1].id,
      5 => frames[i].id,
      _ => null,
    };
  }

  static String nameOf(String id) {
    for (final c in chips) {
      if (c.id == id) return '${c.name} chips';
    }
    for (final f in frames) {
      if (f.id == id) return '${f.name} frame';
    }
    return id;
  }
}
