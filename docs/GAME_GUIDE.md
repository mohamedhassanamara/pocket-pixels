# Writing a Pocket Pixels game

Reference implementation: `lib/games/pixel_pairs/` and `test/games/pixel_pairs_test.dart`.
Read those first and copy their structure.

## Folder layout (`lib/games/<game_id>/`)

- `<game_id>_game.dart` – `class XxxGame extends MiniGame` (const constructor):
  id, title, tagline (one line), howToPlay (2–3 lines separated by `\n`),
  category, `iconSprite` (**exactly 16×16**), `hasEndlessMode`, optional
  `sprites` (extra sprites to warm into the atlas), optional `preLevelNote`.
- `<game_id>_logic.dart` – **pure Dart** (no Flutter imports except none; may
  import `core/rng/seeded_rng.dart` and `games/game_contract.dart`): level
  model, generator (`XxxGenerator.generate(LevelConfig)`), rules, star and score
  functions. Everything here must be unit-testable.
- `<game_id>_view.dart` – rendering + input. Split further if > ~400 lines.
- `<game_id>_sprites.dart` – sprite grids if there are many.
- `README.md` – rules, difficulty curve, star thresholds (short).

Register with one import + one line in `lib/games/game_registry.dart`.

## Contract essentials

- `buildLevel(context, config, onFinish)` returns a widget that is laid out at
  exactly **180×320 logical pixels** (`kGameSize`) by `PixelViewport`, which
  scales it by an integer factor. One logical unit = one art pixel. Pointer
  positions you receive are already in logical units. Draw at integer coords.
- `LevelConfig`: `seed`, `difficulty` (0..1 in the 200 levels, up to 1.25 in Hard and Endless),
  `tier` (difficulty × 29), helpers `lerp(a,b)` / `lerpInt(a,b)`, `modifiers`. Use
  `SeededRng(config.seed)` for all randomness in generation so levels are deterministic.
  Generate from the difficulty, the modifiers and `config.vary`, never from `levelIndex`. See "Depth" below.
- Call `onFinish(LevelResult(...))` **exactly once** with `completed`, `stars`
  (0..3; clearing needs ≥1), `score`, `time: scope.elapsed`, and `stats`.
  Star helpers: `starsLowerBetter`, `starsHigherBetter` in `game_contract.dart`.
- Stats keys with lifetime meaning: `reactionMs` (avg reaction, min tracked),
  `sequence` (Echo length), `popped` (bubbles), `cycles` (breath cycles),
  `lines` (Block Drop), `bricks` (Brick Bounce), `nbackPerfect3` (1 when a
  3-back level is perfect), `accuracy` (0..100 for N-Back trend). Other keys
  are fine and ignored by meta systems.

## Depth: 200 levels, runs and modifiers

A game in Calm, Focus, Memory or Play gets all of this from its generator alone:

- 200 levels in ten Worlds. `difficultyFor(levelIndex)` in `core/difficulty.dart` sets the sawtooth: breathers
  at 5 and 15, a spike at 10, the Gate at 20. Unlocking is in `games/depth/worlds.dart`.
- Hard Mode, Daily Challenge, Endless Run and Weekly Gauntlet play the same generator with other seeds and
  difficulties (`LevelMode`, `meta/runs.dart`). Results are kept under a `LevelKey` such as `n12` or `d20261222`.
- Modifiers (`games/depth/level_modifier.dart`). List the ones that suit the game in `MiniGame.modifiers`.
  The shell applies view and result modifiers. The game itself must read the rule modifiers it lists
  (`config.has(LevelModifier.swift)` and so on).
- Text the player has to read must stay legible under every modifier the game lists.

**Variety.** About seven levels in a row share a tier, so difficulty and random numbers alone make levels that
feel the same. Give every generator styles a player can see (outlines, floor plans, routes, rhythms) and take
one with `config.vary(MyStyle.values)`. The rota deals each style once a round and never twice in a row; pass
another `salt` for a second, independent choice. A style must not change the difficulty much. Add the game to
`looks` in `test/depth/variety_test.dart`, which fails when neighbouring levels look alike.

Never store levels. A level must be valid by construction or checked in the generator, within 50 ms.

## Services: `GameScope.of(context)`

- `scope.sfx(Sfx.x)` – sounds: tap, select, success, fail, pop, levelUp, star,
  tick, whoosh, chime1..chime5 (`chimes` list), bump.
- `scope.haptic(Haptic.light|medium|heavy|select)`.
- `scope.elapsed` – play time excluding pauses (use for timing/stars).
- `scope.paused` – `ValueListenable<bool>`; true during pause/results.
- `scope.progress.value = 0..1` – HUD progress bar.
- `scope.reduceMotion` – skip shake/flash/strobing when true.
- `scope.shapeMode` – colourblind mode: shapes must carry meaning, not colour.

## Game loop for widget games

Extend `GameLoopState<MyView>` (in `games/shared/game_loop.dart`) instead of
`State`. Call `startLoop()` in `initState`; implement `tick(double dt)` (dt in
seconds, clamped, not called while paused). Use `shake()` / `flash()` /
`shakeOffset` / `flashing` for juice (they respect reduce motion).
**Never use `Timer`/`Future.delayed` for game logic** – accumulate dt in
`tick` so pause works. Call `stopLoop()` after finishing.

## Flame games

Use `GameWidget(game: myFlameGame)` as the level widget. The Flame game's size
will be 180×320. Listen to `scope.paused` and call `pauseEngine()` /
`resumeEngine()`. Use `SpriteAtlas.instance.image(sprite)` → `Sprite(image)`
for art, `Paint()..filterQuality = FilterQuality.none..isAntiAlias = false`.
**No allocations in `update`/`render`**: preallocate Paints, Rects, Vectors.
Report results via a callback the widget passes into the Flame game; read time
from the scope captured when building.

## Pixel art rules

- Sprites are `List<String>` grids: hex digit = palette index (see
  `core/pixel/palette.dart`, class `P`), `.` = transparent. All rows equal width.
- Draw with `SpriteAtlas.instance.draw(canvas, sprite, x, y, scale: n)`;
  white masks can be tinted with `drawTinted` / `drawSymbol`
  (`core/pixel/symbols.dart` has 18 distinct 8×8 shapes with colours).
- Paint with `pixelPaint(color)` (antialias off). `strokeRectPx` for 1px borders.
- Colours via `pc(P.teal)` etc. Calm games: teal/lilac/sand/soft tones; Focus
  and Play may use saturated ones. No gradients, blur, rounded corners.
- Pixel text inside games: `PixelText('..', size: 8)` (8px grid font).

## Touch targets

Phones usually render at about 2 dp per art pixel, so the 44 dp minimum is
**22 art pixels**. Give smaller art a larger hit area.

## Tests (`test/games/<game_id>_test.dart`)

- `test/depth/<game_id>_depth_test.dart`: 200 normal and 50 Hard levels with `depth_check.dart`: valid, all
  different, quick to make, difficulty follows the sawtooth.
- Generator test asserting solvability/validity and that
  difficulty rises; determinism per seed; rules; stars.
- Widget test: `await pumpGame(tester, const XxxGame())` from
  `test/helpers/game_harness.dart`, pump ~30 frames, tap, assert
  `tester.takeException()` is null. The global `test/games/smoke_test.dart`
  also runs every registered game.
- Run: `flutter test test/games/<game_id>_test.dart` and
  `dart analyze lib/games/<game_id> test/games/<game_id>_test.dart` (0 issues;
  lints are very_good_analysis, strict). Use `dart format -l 120`.

# Adventure games

Category `GameCategory.adventure`: eight campaigns under `lib/games/adventure/<game_id>/`. Read
`pixel_quest/` first for a side view, `shadow_step/` for a view from above.

## The parts of a campaign

| Class | Job |
|---|---|
| `CampaignGame` | Id, texts, icon, `spec`, `createSim`, `createArtist`, `padFor` |
| `CampaignSpec` | Hero, cover, intro and ending scenes, 6 `WorldSpec`s, 30 target times, post-game modes |
| `StageSim` | The rules of one stage. `step(pad)` runs 60 times a second; no Flutter, no drawing |
| `StageArtist` | Draws a sim on 180x320. The view ends at y = 246, the pad lies below |

Stages are indices 0-29 (world = index / 5, the fifth is the boss); post-game stages start at 30.
A stage starts from a `StageRun`: earlier secrets and a **copy** of the campaign's `data`, which is kept only when
the stage is won. The sim sets `won`, counts `hits` and `falls`, and marks `secrets` bit by bit.
It never plays a sound itself; it adds `Cue`s (sound, haptic, shake, freeze, particles, text).

Stars: cleared; every secret; unhurt **or** within the target time. Target times are about 1.3 to 2 times
what the test bot needs, 20 to 300 seconds.

## Writing a stage

1. Stages are put together from a library of string-grid pieces, documented at the top of the game's
   `*_rooms.dart`, `*_places`, `*_tracks` or stage file. Add a piece or list pieces in a new order.
2. Put a checkpoint about half way. Losing leads back to it; nothing found is lost.
3. Run the game's test. It proves that the way out, keys and secrets can be reached (in Shadow Step: unseen), by
   search or by a bot in the real rules. Do not silence it; change the stage.

## Writing a boss

- At least three attacks and two phases; the second starts at half strength and changes what the player does.
- Every attack has a tell (45 steps or more) before it can hurt, and a way out from anywhere. The tests play
  each attack from several places and fail when no tactic gets through.
- Two to four lines before the fight, 96 characters each at most. Defeat is a cartoon "poof".
- Never loop over a list of the sim while something inside may clear it (being hurt does): use `.toList()`.

## Master Quest, trials, rooms and ghosts

All of it is made from the 30 hand-made stages; the stages themselves are never edited for it.

- **Master Quest** opens after the ending. A `StageRun` with `master: true` makes the sim use its enemy upgrade
  table, extra hazards, and bosses with one more attack and faster tells. `Mirror` flips the *picture and the
  pad*, never the sim, so whatever can be reached in a stage can be reached in its mirror. Text and HUD go
  through `Mirror.upright`.
- **Time Trials**: `CampaignSpec.trialGold` holds a gold time per stage, taken from the test bot or route.
  Silver is 1.25 times that, bronze 1.6 times, unless `trialSpread` says otherwise.
- **Challenge Rooms**: twenty `ChallengeRoom`s per game, a stage plus a `StageRule` (most hits, a time, banned
  buttons, counters in `StageSim.counts`). Every room must be passed by a bot in the tests.
- **Ghosts**: a game that overrides `StageSim.ghostPose` records its best run as a `GhostTape`.
- **Daily stage**: `AdventureDaily.of` picks one unlocked stage and a rule per date.

## Tests

`checkCampaignExtras` checks the points above for a game: data, all Master stages, all rooms.
`test/helpers/campaign_harness.dart` also has the checks every campaign must pass: `checkCampaignData`,
`checkCampaignOnScreen` (first, middle, last and post-game stages, ending, THE END) and
`checkCampaignDrawing`. Add the stage and boss tests of the game itself.

# Casino games

Extend `CasinoGame` (`lib/casino/casino_game.dart`) and write the view's state as a
`CasinoTableState` (`lib/casino/casino_table.dart`), which already draws the header, bet
chips, odds button, action button and out-of-chips panel, settles chips, tracks the table goal
and calls `onFinish`.

- You draw only the play area: **180 × 232** (`CasinoTableState.tableHeight`) in
  `buildTable`. The action button calls `onAction()`.
- Round flow: `playRound((bet) => RoundOutcome(...))` draws and saves the result at once;
  animate it; call `revealRound()` exactly once at the end. It returns null if it could
  not start. `rolling` is true in between. Override `tick` and call `super.tick(dt)`.
- `rng` is the table's fair `SeededRng`. **Draw the outcome first, animate second**: the
  picture must show exactly the drawn result. Never steer visuals toward near-misses, and
  never react to the bankroll, the mission or past rounds.
- Bets are 10, 25 or 50. Payouts are whole chips; check rounding does not move the RTP
  out of range.
- **RTP must be 90–97% for every bet size and every option** (risk level, bet type, card
  theme, line count). `odds` must be computed from the same tables the game draws from,
  never typed in by hand.
- `tables`: exactly 15 `TableMission`s using the factories in
  `lib/casino/table_session.dart`, easiest first. Text in the goal must match the rule and
  fit two lines of 21 characters. The first table is `TableMission.play`. No goal may
  need large bets or reward losing. Each table takes under 5 minutes.
- `CasinoTableState` shows the result dialog after every round: stake, return, balance. Give it only facts.
- Tone: light arcade. No sirens, "jackpot", "so close", "one more" or urgency.
- No coins, gold or XP anywhere in the game.
- Tests: exact RTP in 0.90–0.97 for all options; a simulation of ≥ 100,000 rounds per
  option agreeing with the exact value (tolerance sized to the variance, fixed seed);
  shown chances sum correctly; every table's goal reached in between 20% and 95% of
  simulated attempts (except `play`); and a widget test that plays a round through
  `pumpGame` and checks the chip count.
