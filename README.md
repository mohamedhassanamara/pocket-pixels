# Pocket Pixels

Tiny retro pixel-art mini-games for phones, fully offline. Levels take under
5 minutes (most take 1–3). The games fall into these groups:

| Category | Goal | Games |
|---|---|---|
| **Calm** | Relieve stress | Bubble Pop, Breath Orb, Sand Garden, Tidy Up, Pixel Paint, Koi Pond |
| **Focus** | Train attention | Color Clash, Number Hunt, Go / No-Go, Arrow Flanker, Steady Path, Odd One Out |
| **Memory** | Train working memory | Pixel Pairs, Echo Tones, Grid Recall, N-Back Blocks, Market List, Room Shift |
| **Play** | Have fun | Slide 15, Light Flip, Crate Push, Brick Bounce, Block Drop, Pipe Flow |
| **Adventure** | Quests and heroes | Dungeon Dash, Sky Ruins, Boss Duel, Tactics Camp, Arrow Ranger, Rune Gate, plus **Story Mode** |
| **Casino** | Play chips only | Pixel Slots, Mega Reels, Pixel Derby, Lucky Wheel, Plinko Drop, Scratch & Win |

There are no ads, accounts, backend, analytics or network calls. Progress lives
on the device in `shared_preferences`.

Casino uses virtual chips with no value. They cannot be bought, sold or turned
into coins, gold, XP or anything else, and nothing tops them up except one refill to 1,000,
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
  progress/        PlayerProfile + models (versioned JSON), migration, repository,
                   XP math, applyResult (rewards), ProgressController (Riverpod)
  adventure/       hero (classes, stats, gear, look), hub/hero/camp screens, story (data in
                   story/chapters/, map, dialogue, credits)
  casino/          bankroll rules and service, table goals, CasinoGame + shared table UI, odds
  meta/            streaks (with weekly freeze), daily missions, achievements, shop, pets, daily mix
  games/           game_contract.dart, game_registry.dart, shared/ (GameShell, HUD,
                   pause/tutorial/mood overlays, results, GameLoopState), one folder per game
  screens/         splash, home, category, level select, stats, shop, achievements, settings,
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

## Adding a new game

1. Create `lib/games/<game_id>/` with a `MiniGame` subclass, a pure logic and
   generator file, a view, a 16×16 icon sprite and a short `README.md`.
2. Add one import and one line to `lib/games/game_registry.dart`.
3. Add `test/games/<game_id>_test.dart` that checks every generated level is
   valid or solvable. The shared smoke test picks up registered games on its own.

The full checklist is in [docs/GAME_GUIDE.md](docs/GAME_GUIDE.md). Pixel Pairs
(`lib/games/pixel_pairs/`) is the reference implementation.

## Adding a story chapter

1. Add the boss (name, sprites, patterns per phase) to `BossData.all` in
   `lib/games/boss_duel/boss_data.dart`.
2. Copy a file in `lib/adventure/story/chapters/` and fill in eight nodes plus the
   boss: dialogue lines, game id, objective, fixed seed, difficulty and `params`.
   `docs/GAME_GUIDE.md` lists the params each game understands. Chapter `n` uses
   boss index `9 + n`.
3. Add it to `StoryData.chapters`, and a map decoration to `Scenery.byChapter`.
4. Point `gearId` and `skinId` at a gear piece and hero skin that nothing else gives.

`test/adventure/story_test.dart` checks the structure and `story_ui_test.dart` runs
every mission.

## Adding a casino game

1. Extend `CasinoGame` (six `tables` and `odds`) and `CasinoTableState` (the shared
   chip header, bet picker, odds button and out-of-chips panel).
2. Draw the outcome from `rng` first and animate it afterwards. Calculate `odds` from
   the same numbers the game draws from.
3. Keep the return to player between 90% and 97% for every option and bet, and prove
   it in the test: exact value plus a simulation of at least 100,000 rounds.
4. Add its rewards to `CasinoRewards` and register it.

## Font license

The UI uses **Press Start 2P** by CodeMan38, bundled in `assets/fonts/` under
the SIL Open Font License 1.1 (see `assets/fonts/OFL.txt`). It is registered
with Flutter's `LicenseRegistry`, so it shows on the in-app licenses page.
