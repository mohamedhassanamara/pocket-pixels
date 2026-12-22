# Plan: depth upgrade

Branch `feature/depth-upgrade`, cut from `main`. Nothing here is merged by Claude.

## Shared design

- `lib/core/difficulty.dart`: `difficultyFor(levelIndex)` over 200 levels. World *w* runs from a little below the
  Gate of World *w-1* up to its own Gate (`0.1 * (w + 1)`). Levels 5 and 15 of a World are breathers, level 10 is a
  spike, level 20 is the Gate. Hard Mode adds 0.25; Endless climbs to the same cap, 1.25.
- `LevelConfig` gets a `mode`, `modifiers` and `tier`: the difficulty on the old 0-29 scale, up to 36 in Hard and
  Endless. Generators ask for `tier`, `lerp` and modifiers and never for the level number.
- Levels are never stored. Seed = hash(game id, level key). Records are kept under a `LevelKey`:
  `n12` normal, `h12` hard, `d20261222` daily, `e0` endless, `c4` classic or gallery, `m4` master, `t4` trial,
  `x4` challenge. Schema 5.
- Worlds: 10 per game, names and colours by category. A World opens with the Gate before it cleared and 24 of 40 stars.
  A World that already holds a result stays open, so nobody loses access through the upgrade.
- Modifiers start in World 4, at most 2, drawn by seed. *View* modifiers (mirror, upside down, fog, negative, sway,
  weather, light) are laid over any game by the shell. *Rule* modifiers (swift, decoys, marathon) are read by the
  generator. *Result* modifiers (sharp, time bonus) change what a result is worth. Calm games only use light, weather
  and music moods.
- Runs: Endless and the Weekly Gauntlet are chains of levels played through the normal shell.
- Mastery: Bronze 100, Silver 250, Gold 400, Platinum 520, Diamond 600 normal stars. It frames the game card and
  unlocks the badge of that game, worn on the Home screen.

## The 32 level games

"Tier" is 0 at level 1, 29 at level 200 and 36 at the cap.

| Game | What grows with difficulty | Validity | Modifiers |
|---|---|---|---|
| Bubble Pop | targets, colours, then patterns, speed | target always spawns again | light, weather, mood |
| Breath Orb | cycles; 12 breathing patterns | timeline between 40 s and 4 min | light, weather, mood |
| Sand Garden | strokes, waves, rings, spirals, coverage | every stroke inside the grid | light, weather, mood |
| Tidy Up | things, places, sorting rule | every thing has a place | light, weather, mood |
| Pixel Paint | picture size and colours, drawn by a generator | every colour used, enough painted | light, weather, mood |
| Koi Pond | fish, wishes, currents | bot reaches the goal | light, weather, mood |
| Lantern Drift | lanterns, shapes, wind | every lantern can reach its star | light, weather, mood |
| Rain Window | drops, trails, pictures | picture can be cleared in full | light, weather, mood |
| Color Clash | colours, conflict share, window | answers on screen | swift, decoys, marathon, sharp, fog |
| Number Hunt | grid, distractors | permutation of 1..N | decoys, sway, fog, sharp, bonus |
| Go / No-Go | window, no-go share, look-alikes | both kinds present | swift, decoys, marathon, sharp, sway |
| Arrow Flanker | directions, conflict, window | one right answer | swift, decoys, marathon, sharp, mirror |
| Steady Path | corridor width, length, turns | BFS from start to end | mirror, upside down, sharp, bonus, negative |
| Odd One Out | grid, subtlety, boards | exactly one odd picture | marathon, sway, sharp, bonus, fog |
| Signal Watch | length, window, rare targets | targets spaced | swift, decoys, sharp, negative, fog |
| Quick Count | crowd, look-alikes, flash | right answer offered | swift, decoys, marathon, sharp, sway |
| Pixel Pairs | grid | every card twice | mirror, sway, sharp, bonus, negative |
| Echo Tones | length, tempo | playable sequence | swift, marathon, sharp, mirror, negative |
| Grid Recall | grid, lit cells, flash | pattern fits | swift, marathon, sharp, decoys, negative |
| N-Back Blocks | N, tempo, length | enough matches | swift, marathon, sharp, negative, mirror |
| Market List | list, shelf, order | list is on the shelf | swift, marathon, sharp, sway, fog |
| Room Shift | objects, changes, rounds | changes are visible | swift, marathon, sharp, bonus, negative |
| Trail Recall | grid, length, crossings | trail is connected | swift, marathon, sharp, mirror, negative |
| Tone Pairs | pairs, closeness | every tone twice | sharp, sway, bonus, negative |
| Slide 15 | board, scramble | scrambled from solved | mirror, bonus, sharp, negative, fog |
| Light Flip | board, presses | GF(2) solver | mirror, bonus, sharp, negative, sway |
| Crate Push | room, crates, pushes | reverse pulls, then BFS | mirror, upside down, sharp, bonus, negative |
| Brick Bounce | layout, hard bricks, speed | every brick reachable | mirror, swift, fog, sharp, negative |
| Block Drop | goal, gravity, junk rows | goal within the time limit | mirror, swift, fog, sharp, negative |
| Pipe Flow | board, bridges, colours | grown from a solved network | mirror, bonus, sharp, negative, fog |
| Gem Swap | goals, colours, moves | playing bot wins | mirror, sharp, bonus, negative, fog |
| Laser Mirrors | board, pieces, sockets | exhaustive solver | mirror, upside down, sharp, bonus, negative |

Crate Push keeps its 30 hand-made levels as the World "Classic", Pixel Paint its pictures as "Gallery".

## Adventure (campaigns untouched)

| Game | Ghost | Master Quest changes |
|---|---|---|
| Pixel Quest | yes | mirrored, tougher creatures, extra hazards, bosses with a new attack |
| Hollow Blade | | mirrored rooms, tougher foes, bosses with a new attack |
| Star Courier | | mirrored, denser waves, bosses with a new pattern |
| Knight Brawl | | mirrored, tougher line-ups, bosses with a new attack |
| Mine Runner | yes | mirrored, faster carts, extra hazards, new boss attack |
| Pixel Rally | yes | mirrored tracks, faster rivals, extra hazards, champions with a new trick |
| Shadow Step | | mirrored, sharper guards, new boss attack |
| Tiny Saga | | mirrored, tougher foes, new boss move |

All eight: bronze, silver and gold time trials per stage with a board of the five best times, 20 Challenge Rooms,
one daily stage with a fixed rule. Gold times are checked against the scripted routes of the tests.

## Casino

15 tables per game instead of 6. No other change; the bankroll code is not touched.

## Tests

`test/depth/` holds one validator per level game: 200 normal and 50 hard levels, valid, on the curve, all different,
quick to generate. The old tests of each game keep checking its rules over the whole difficulty range.
