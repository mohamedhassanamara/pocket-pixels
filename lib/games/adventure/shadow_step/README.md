# Shadow Step

Top-down stealth. Miso the raccoon takes the stolen toys back.

| File | What it holds |
| --- | --- |
| `shadow_rooms.dart` | The library of rooms (15 tiles wide), the rounds of the guards, and the 36 routes |
| `shadow_map.dart` | Stacks the rooms of a route, walls, lines of sight, light barriers, way finding |
| `shadow_guard.dart` | Guard, hound and lamp: rounds, view cones, moods |
| `shadow_boss.dart` | The six halls: which senses the owner uses in which phase |
| `shadow_sim.dart` | Rules: sneaking, running, noise, pebbles, bushes, locks, alarm, checkpoints |
| `shadow_extras.dart` | Master Quest tables, gold times, the twenty challenge rooms |
| `shadow_artist.dart`, `shadow_sprites.dart` | Pictures |
| `shadow_story.dart` | Story, worlds, music, targets, post-game |

## A new room

Add it to `ShadowRooms.all`: first row is the wall with the way on, the bottom is open. Give every guard glyph a round
such as `R4 W2 L4 W2` (it must end where it began) and put the letter into a route. A route has one treasure
room (`T` or `U`), ends with `E`, has checkpoints `|` and, in the campaign, three secret rooms.

`test/games/adventure/shadow_step_route_test.dart` searches space and time for a way through each stage on which nobody
ever sees the hero, and then walks that way in the real rules. A stage without such a way fails the test.

## A new sense for a boss

Add it to `Sense`; `_begin` and `_act` move it, `exposed` says who is noticed, `ShadowArtist._senses` draws it and
`_sign` announces it. The hall tests check that it can be fooled from anywhere, in both phases.

## Master Quest, time trials, challenge rooms

All of it is data in `shadow_extras.dart`; the campaign never reads it.

**Master Quest** (`run.master`): `kMasterGuards` makes guards better at their job, one doorway in `kMasterGates` gets a
light barrier, and every owner has one new sense (`kMasterSenses`) and warns for three quarters of the usual time. The
picture is mirrored by the view; the rules know nothing about it. Every Master stage must still have an unseen way.

**Time trials:** `kShadowGold`. Being seen costs nothing there, so the fastest way is to run. The runs behind the times
are written down in `shadow_step_extras_runs.dart` and replayed by the test, with about a tenth on top.

**Challenge rooms:** `kShadowRooms`. Rules can count `alerts`, `caught`, `heard` (guards who went to look), `pebbles`
and `slips` at locks. Options are `pebbles`, `hearts` and `hounds`. `from: 1` starts at the flag.
