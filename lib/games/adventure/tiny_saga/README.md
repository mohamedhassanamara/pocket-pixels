# Tiny Saga

A small turn-based role-playing game: a tinker, a kite rider and a baker bring the stolen songs back.

| File | What it holds |
| --- | --- |
| `saga_rules.dart` | The three classes, skills, items, levels, the party's save and the one damage formula |
| `saga_foes.dart` | Eighteen foes, six bosses with two phases each, the First Echo |
| `saga_extras.dart` | Master Quest moves and spots, gold times, the twenty challenge rooms |
| `saga_battle.dart` | Turns, timed strikes (the closing ring), rewards |
| `saga_menu.dart` | The list used by battles and shops, for pad and taps |
| `saga_map.dart` | The library of places (15x12 tiles) and the 35 maps |
| `saga_sim.dart` | Walking, foes on the road, key and gate, inn, fire, shop, checkpoints |
| `saga_talk.dart`, `saga_story.dart` | What people say, story, worlds, music, targets, post-game |
| `saga_artist.dart`, `saga_sprites.dart` | Pictures |

The party lives in the campaign's own save data under `party` and is kept when a stage is cleared. Whoever starts a stage
with too low a level is raised to `floorLevel`, so any open stage can be played (Daily Mix, skipped stages).

## A new stage

Put place letters into `SagaMaps.stages`, rows from north to south. Neighbouring places are joined by themselves. A
normal stage needs a start (`H` or `h`), the exit `x`, the key room `k` and three of `s t u v`; a boss stage needs `B`.

## Balance

`test/helpers/saga_bot.dart` plays the whole saga in the real rules, from meeting every second ring to meeting none. After
changing numbers run `test/games/adventure/tiny_saga_test.dart`: nobody who meets half of the rings may lose, and even
who never presses gets through with a few rests.

## Master Quest, time trials, challenge rooms

Everything here hangs on `run.master`, `run.options` and `run.from`; the campaign never sees it.

- **Master Quest:** every foe knows one more move (`kMasterMoves`), every boss a trick of its own in both phases
  (`kMasterTricks`). A `Trick` changes the ring (feint, hurry, hush) or the foe (sap, shell, tide). Rings close sooner
  (`masterRing`, never under 21 steps). Foes are as strong as somebody who has just seen the ending can bear and keep up
  with stronger parties (`masterLevel`); a party that is behind is raised to level 20. `masterSpots` adds one group of
  foes and some brambles, always at the same places and never in a narrow spot.
- **Time trials:** `kSagaGold` is measured with a party that has only just reached the stage, no shopping.
- **Challenge rooms:** the party is the same for everybody (options `level`, `gear`, `buns`, `teas`, `bells`, `solo`), so a
  room can always be won. `fight` makes the room one single battle; losing it loses the room. Counters for rules are in
  `SagaSim.counts`: turns, attacks, skills, items, guards, perfects (rings of foes met to the step), battles, rests, buys,
  chests, brambles. A counter that never moved is simply missing.
