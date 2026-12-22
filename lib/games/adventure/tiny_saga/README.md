# Tiny Saga

A small turn-based role-playing game: a tinker, a kite rider and a baker bring the stolen songs back.

| File | What it holds |
| --- | --- |
| `saga_rules.dart` | The three classes, skills, items, levels, the party's save and the one damage formula |
| `saga_foes.dart` | Eighteen foes, six bosses with two phases each, the First Echo |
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
