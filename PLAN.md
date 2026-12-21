# Pocket Pixels — Plan

An offline, portrait, phones-first Flutter app with 20 retro pixel mini-games in
four categories (Calm, Focus, Memory, Play). No network, no ads, no accounts.

## Architecture

```
lib/
  main.dart                 # bootstrap: prefs, sprite atlas, audio, ProviderScope
  app/                      # PocketPixelsApp, router (go_router), theme, bootstrap providers
  core/
    pixel/                  # palette, sprites (string grids), SpriteAtlas, PixelText,
                            # PixelButton/Panel/Dialog, PixelCanvas (integer-scaled viewport)
    audio/                  # Synth (square/triangle/noise → WAV bytes), Sfx enum, AudioService
    haptics/                # Haptics service honouring settings
    rng/                    # SeededRng (wraps dart:math Random with helpers)
    utils/
  progress/                 # PlayerProfile, GameProgress, LevelRecord, Settings, XP math,
                            # ProgressRepository (+ SharedPreferences impl), migrations
  meta/                     # daily missions, streaks, achievements, shop, daily mix, mood
  games/
    game_contract.dart      # MiniGame, LevelConfig, LevelResult, GameCategory
    game_registry.dart      # the single list of games
    shared/                 # GameShell (HUD, pause, tutorial), ResultsScreen, helpers
    <game_id>/              # <name>_game.dart (definition), _logic.dart (pure), _view.dart,
                            # _generator.dart (when generated), README.md
  screens/                  # splash, home, category, level select, profile/stats, shop,
                            # achievements, settings, sprite gallery (debug)
test/
```

Data flow: games are pure UI + pure logic. A game reports a `LevelResult` via
`onFinish`; the `GameShell` hands it to `ProgressController`, which updates
the profile (stars, XP, coins, streak, missions, achievements) and persists
through `ProgressRepository`.

## Rendering

- Each game draws into a fixed logical canvas (default 180×320) via
  `PixelCanvas`, which picks the largest integer scale that fits, centres it,
  and letterboxes with the palette background. Painters use
  `FilterQuality.none` and `isAntiAlias = false`.
- Menus use `PixelText` (Press Start 2P, bundled), square 1px borders and a
  2px drop shadow on buttons. No rounded corners, gradients or blur.
- Sprites are `List<String>` grids; `SpriteAtlas.load()` renders each one to a
  `ui.Image` once at startup (1 texel per cell) and painters scale them with
  nearest neighbour.

## Audio

`Synth` builds 8-bit mono 22.05 kHz 16-bit PCM WAV bytes from note specs
(wave, start/end frequency, duration, ADSR-ish envelope, volume). All SFX are
generated once at startup and cached. `AudioService` plays them with a small
pool of `AudioPlayer`s using `BytesSource`. A soft looping ambient pad plays in
Calm games when music is enabled.

## Games (30 levels each; difficulty = levelIndex / 29)

Order of implementation follows the brief. Real-time games (Bubble Pop, Brick
Bounce, Block Drop) use Flame; Steady Path uses a CustomPainter with a ticker
since its "loop" is just pointer tracking; everything else uses widgets +
CustomPainter.

## Decisions

- **Material import**: Flutter 3.50 deprecates `package:flutter/material.dart`
  in favour of `package:material_ui/material_ui.dart`; we use the latter.
- **Font**: Press Start 2P TTF bundled in `assets/fonts/` (OFL, license file
  included). No `google_fonts` dependency, so no network use.
- **Lints**: `very_good_analysis` with a few noisy rules disabled
  (`public_member_api_docs`, 80-col limit).
- **Logical resolution**: 180×320 for all games (9:16) to keep one mental
  model.
- **Stars**: each game defines thresholds in its logic class so they can be
  unit-tested. Calm games give 3 stars for finishing (Breath Orb always 3).
- **XP**: +10 XP per new star, +20 XP for a first clear, +2 XP per replay
  clear. Player level n requires `50 * n * (n + 1) / 2` total XP
  (triangular curve). Titles every few levels.
- **Coins**: +5 per first clear, +2 per new star, +1 per replay clear,
  +15 per completed daily mission.
- **Streak freeze**: one per ISO week; consumed automatically when exactly one
  day is missed. A gap of two or more days resets the streak.
- **Daily missions**: three drawn from a template pool with a `SeededRng`
  seeded by `yyyymmdd`; progress is tracked per date and resets when the date
  changes.
- **Endless modes**: Bubble Pop (zen), Sand Garden (sandbox), Block Drop
  (endless), Brick Bounce (endless). Endless runs are launched with
  `LevelConfig.endless` (levelIndex −1) and do not touch level progress.
- **Crate Push**: 30 hand-made levels verified by a BFS solver in tests.
- **Pixel Paint**: 30 hand-made pictures from 12×12 to 24×24 as sprite grids.
- **Slide 15 / Light Flip**: scrambled by random legal moves / presses from the
  solved state, so always solvable. Light Flip's optimal count is computed by
  GF(2) Gaussian elimination (min-weight over the null space).
- **Steady Path**: corridor generated as a random walk on a coarse grid of
  waypoints that always progresses downward, so it is connected by
  construction.
- **Tests**: smoke test pumps level 1 of every registered game with audio
  disabled (a no-op `AudioService` override) to avoid platform channels.
- **Cosmetics**: themes swap the menu accent palette; HUD frames change panel
  border colours; pets are small animated sprites on Home.
- **Mood check-in**: optional, defaults on, stored as (date, gameId, before,
  after) tuples; shown as a tiny bar trend in Stats. Never framed as medical.
- **Orientation**: locked to portrait via `SystemChrome` plus platform config.
- **No INTERNET permission** in the Android main manifest.
- **Integer scaling in device pixels**: one art pixel is a whole number of
  *device* pixels, not dp. Flooring in dp left games tiny on short phones.
- **Flame** runs Bubble Pop, Brick Bounce and Block Drop; the other games use a
  small ticker (`GameLoopState`) with widgets or `CustomPaint`.
- **Touch targets**: phones land near 2 dp per art pixel, so 44 dp is 22 art px.
- **Leaving the app** pauses the running game and silences the ambient pad.
- **Extra disabled lints**: see `analysis_options.yaml` for the full list.
- **Debug start route**: `--dart-define=START=/play/bubble_pop/0` opens a route
  directly.
