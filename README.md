# Pocket Pixels

Forty-eight small retro pixel-art games for phones, eight in each of six categories, fully
offline. Levels take under 5 minutes (most take 1–3), and there are enough of them for months.

| Category | Goal | Games |
|---|---|---|
| **Calm** | Relieve stress | Bubble Pop, Breath Orb, Sand Garden, Tidy Up, Pixel Paint, Koi Pond, Lantern Drift, Rain Window |
| **Focus** | Train attention | Color Clash, Number Hunt, Go / No-Go, Arrow Flanker, Steady Path, Odd One Out, Signal Watch, Quick Count |
| **Memory** | Train working memory | Pixel Pairs, Echo Tones, Grid Recall, N-Back Blocks, Market List, Room Shift, Trail Recall, Tone Pairs |
| **Play** | Have fun | Slide 15, Light Flip, Crate Push, Brick Bounce, Block Drop, Pipe Flow, Gem Swap, Laser Mirrors |
| **Adventure** | Quests and heroes | Pixel Quest, Hollow Blade, Star Courier, Knight Brawl, Mine Runner, Pixel Rally, Shadow Step, Tiny Saga |
| **Casino** | Play chips only | Pixel Slots, Mega Reels, Pixel Derby, Lucky Wheel, Plinko Drop, Scratch & Win, Dice Duel, Matchday |

**Calm, Focus, Memory, Play:** 200 levels per game in ten Worlds of 20, each ending in a Gate; Hard Mode for every
finished World; modifiers from World 4 on; an Endless Run; a Daily Challenge; mastery ranks from Bronze to
Diamond. The Weekly Gauntlet chains five games.

**Adventure:** 30 hand-made stages with a story, then a remixed Master Quest, Time Trials with a best-time board, 20
Challenge Rooms per game and one stage of the day. Pixel Quest, Pixel Rally and Mine Runner race you against
the ghost of your best run.

**Casino:** 15 tables per game and nothing beyond that.

There are no ads, accounts, backend, analytics or network calls. Progress lives
on the device in `shared_preferences`.

Casino uses virtual chips with no value. They cannot be bought, sold or turned
into coins, XP or anything else, and nothing tops them up except one refill to 1,000,
seven days after the balance reached 0. Every game shows its
real odds. The whole category can be hidden in Settings.

## Running

Requires Flutter stable 3.50+ (Dart 3.14).

```bash
flutter pub get
flutter run            # pick an iOS simulator / Android emulator / device
flutter analyze        # expected: No issues found
flutter test
```

To regenerate the launcher icons after you change `tool/make_icon.py`:

```bash
python3 tool/make_icon.py assets/icon && dart run flutter_launcher_icons
```

## Architecture

```
lib/
  main.dart        bootstrap: load profile, warm sprite atlas, init audio, ProviderScope
  app/             App widget, go_router routes, theme, pixel-wipe transition
  core/pixel/      16-colour palette, string-grid sprites, SpriteAtlas (ui.Image cache),
                   PixelViewport (integer scaling + letterbox), pixel widgets, symbols
  core/audio/      Synth (square/triangle/noise/sine → WAV bytes), SFX recipes, AudioService
  core/haptics/    HapticsService (respects settings)
  core/rng/        SeededRng for deterministic level generation
  core/difficulty.dart  the sawtooth over 200 levels
  progress/        PlayerProfile + models (versioned JSON), migration, repository,
                   XP math, applyResult (rewards), ProgressController (Riverpod)
  casino/          bankroll rules and service, table goals, CasinoGame + shared table UI, odds
  meta/            streaks (with weekly freeze), daily missions, achievements, shop, pets, daily mix,
                   Endless Run and Weekly Gauntlet rules
  games/           game_contract.dart, game_registry.dart, shared/ (GameShell, HUD,
                   pause/tutorial/mood overlays, results, GameLoopState), one folder per game
                   games/depth/ has Worlds, modifiers, mastery ranks and play modes
                   games/adventure/ holds the eight campaigns and their shared layer
  screens/         splash, home, category, level select, stats, shop, achievements, trophy hall, settings,
                   daily tab, gauntlet, runs, challenge rooms,
                   sprite gallery (debug)
```

- **State:** `flutter_riverpod`. `progressProvider` holds the `PlayerProfile`.
  Each change copies the profile, applies the change, publishes it and saves
  it through `ProgressRepository`.
- **Rendering:** every game lays out at 180×320 logical pixels. `PixelViewport`
  scales each to the largest whole number of device pixels that fits and fills the
  leftover space with the background colour. Sprites are Dart string grids
  (hex digit = palette index, `.` = transparent). They are rendered once to
  `ui.Image`s and drawn with `FilterQuality.none`.
- **Audio:** every sound is synthesised at startup into in-memory WAV bytes and
  played with `audioplayers`. The app ships no audio files.
- **Games:** each game keeps its logic (pure Dart, unit-tested) apart from its
  view. Grid and turn-based games use widgets and `CustomPainter`. Real-time
  arcade games use Flame. All of them go through the same `MiniGame` contract,
  and `GameShell` wraps every one of them with the HUD, pause menu, tutorial
  and results screen.

## Levels

No level is stored. `LevelConfig` carries a seed, a difficulty and modifiers; each game's generator turns them into a
level that is valid by construction or checked by a solver. Every way to play uses the same generator with other
seeds. The tests make all 200 normal and 50 Hard levels of every game and check that they are valid, all different and
follow the difficulty curve. See [docs/GAME_GUIDE.md](docs/GAME_GUIDE.md).

## Adventure

Each Adventure game is a campaign of its own: six worlds of four stages and a boss, a story with an
ending, a world map and a post-game. A campaign has its own engine in
`lib/games/adventure/<game_id>/`. Only what is the same everywhere is in
`lib/games/adventure/shared/`: the map, story player, on-screen pad, fixed 60-steps-a-second
loop, checkable star rules, saving, tile collision and the tune composer.

- **Rules are plain Dart** (`StageSim`): pad in, state out. Tests play the real rules with bots.
- **Pictures are separate** (`StageArtist`): they only read the simulation.
- **Everything told is data** (`CampaignSpec`): worlds, stage names, bosses, dialogue, targets.
- Finishing all eight opens a last story in the Trophy Hall and golden cartridges.

How to write stages and bosses is in [docs/GAME_GUIDE.md](docs/GAME_GUIDE.md#adventure-games); each game's
`README.md` explains its own map format.

## Adding a new game

1. Create `lib/games/<game_id>/` with a `MiniGame` subclass, a pure logic and
   generator file, a view, a 16×16 icon sprite and a short `README.md`.
2. Add one import and one line to `lib/games/game_registry.dart`.
3. Add `test/games/<game_id>_test.dart` that checks every generated level is
   valid or solvable. The shared smoke test picks up registered games on its own.

The full checklist is in [docs/GAME_GUIDE.md](docs/GAME_GUIDE.md). Pixel Pairs
(`lib/games/pixel_pairs/`) is the reference implementation.

## Adding a casino game

1. Extend `CasinoGame` (fifteen `tables` and `odds`) and `CasinoTableState` (the shared
   chip header, bet picker, odds button and out-of-chips panel).
2. Draw the outcome from `rng` first and animate it afterwards. Calculate `odds` from
   the same numbers the game draws from.
3. Keep the return to player between 90% and 97% for every option and bet, and prove
   it in the test: exact value plus a simulation of at least 100,000 rounds.
4. Add its rewards to `CasinoRewards` and register it.

Every round ends in the shared result dialog (`CasinoTableState` shows it): what was staked, what came
back and the balance, in the same calm style for a win and a loss. A loss is never dressed up as a near
win, there is no auto-play, and no urging text. Casino never counts for streaks, missions, XP, coins or
the Daily Mix.

## Font license

The UI uses **Press Start 2P** by CodeMan38, bundled in `assets/fonts/` under
the SIL Open Font License 1.1 (see `assets/fonts/OFL.txt`). It is registered
with Flutter's `LicenseRegistry`, so it shows on the in-app licenses page.
