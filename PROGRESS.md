# Progress

Milestones from the brief. After each: `flutter analyze` (0 issues) and `flutter test` (green).

- [x] 1. Project setup, dependencies, lint rules, folder structure, router, theme
- [x] 2. Core pixel system (palette, sprite atlas, pixel text, widgets, sprite gallery)
- [x] 3. Audio synth + SFX service, haptics
- [x] 4. Progress models, repository, XP/stars logic, with tests
- [x] 5. Game contract, registry, shared shell (HUD, pause, tutorial, results)
- [x] 6. Home, category, level select, settings screens wired to real data
- [x] 7. Games (one at a time):
  - [x] Pixel Pairs
  - [x] Number Hunt
  - [x] Bubble Pop
  - [x] Breath Orb
  - [x] Light Flip
  - [x] Slide 15
  - [x] Echo Tones
  - [x] Color Clash
  - [x] Grid Recall
  - [x] Tidy Up
  - [x] Go / No-Go
  - [x] Arrow Flanker
  - [x] Market List
  - [x] N-Back Blocks
  - [x] Crate Push
  - [x] Pixel Paint
  - [x] Sand Garden
  - [x] Steady Path
  - [x] Brick Bounce
  - [x] Block Drop
- [x] 8. Meta systems UI: daily missions, daily mix, streaks, achievements, shop, stats, mood
- [x] 9. Polish: transitions, reduce motion, colorblind mode, empty states, app icon, splash
- [x] 10. Final analyze + tests, README, summary

## Notes for a resuming session

- Material is imported from `package:material_ui/material_ui.dart` (Flutter 3.50).
- Logic for meta systems (streak, missions, achievements) lives in `lib/meta/` and is
  applied by `lib/progress/apply_result.dart`; UI is under `lib/screens/`.
- Games are written by following `docs/GAME_GUIDE.md`; `lib/games/pixel_pairs/` is the reference.

## Summary

20 offline mini-games in four categories (Calm, Focus, Memory, Play), 30 levels each,
plus endless modes for Bubble Pop, Sand Garden, Brick Bounce and Block Drop. Around them:
XP and titles, coins and a cosmetics shop, three daily missions, a daily mix, streaks with
a weekly freeze, 28 achievements, stats and an optional mood check-in. Art is Dart string
grids, sound is synthesised at runtime, progress is versioned JSON on the device.

### Checked

- `flutter analyze`, `dart format` and `flutter test`. Every menu and every game's level 1
  is laid out at 320x568 and 1024x1366, at text scale 1 and 2.
- Levels 1 and 30 of all games viewed as rendered frames at 390x844.
- iPhone 17 Pro simulator: Crate Push level 1 played to the results screen, part of a
  Bubble Pop level, menus, saved progress after relaunch.
- Android release APK builds and requests no INTERNET permission.

### Not checked

- Nothing has run on a physical device or an Android emulator.
- 60 fps has not been profiled. Sound and haptics have not been heard or felt (the
  simulator log shows no audio errors).
- The other 18 games have been tested by automated tests and still frames, not by hand.
  Difficulty and star thresholds are not tuned with real players.

### Known limitations

- Touch targets below 44 dp: Pixel Paint cells (about 14 dp in 24x24 pictures; painting
  works by dragging) and Steady Path's corridor (about 26 dp when narrowest, by design).
  Sizes assume 2 dp per art pixel; screens narrower than about 360 dp scale smaller.
- Menu text grows with the system setting up to 1.5x, then stops. Text inside game
  canvases does not scale.
- Steady Path only ever heads downward.
- Slide 15 stars compare against scramble length, not the true shortest solution.
- Crate Push does not warn when a crate is stuck; undo and restart are free. Its level
  data file is 428 lines, slightly over the 400-line goal.
- Block Drop has no soft drop. Line missions there and Brick Bounce levels end at 4:30.
- Timed Focus rounds and N-Back need roughly 50-60% accuracy to clear.
- The Android release build is signed with the debug key (Flutter's default); set up a
  real key before publishing.

# Expansion

Plan and decisions: `PLAN_EXPANSION.md`. Rules for new games: `docs/GAME_GUIDE.md`.

- [x] 1. Read the existing code, write `PLAN_EXPANSION.md`
- [x] 2. Contract, migration + test, category colours, home grid
- [x] 3. Part A: [x] Odd One Out [x] Koi Pond [x] Room Shift [x] Pipe Flow
- [x] 4. Hero, stats, gear, gold, camp shop, hero screen
- [x] 5. Adventure: [x] Dungeon Dash [x] Boss Duel [x] Rune Gate [x] Arrow Ranger [x] Tactics Camp [x] Sky Ruins
- [x] 6. Story Mode: map, data, dialogue, chapter bosses, rewards, credits
- [x] 7. Casino foundation: bankroll, refills, odds, toggles, reminder
- [x] 8. Casino: [x] Pixel Slots [x] Scratch & Win [x] Lucky Wheel [x] Plinko Drop [x] Mega Reels [x] Pixel Derby
- [x] 9. Daily mix, missions, awards, stats, Hide Casino everywhere
- [x] 10. Polish, final tests, README, summary

## Expansion summary

- 36 games, six per category. Story Mode has 6 chapters: 36 missions, 12 dialogue scenes and 6 bosses.
- Saves moved to schema 2. Checked with a fixture written by the old app and by
  upgrading a real install in the simulator.
- Every level or mission of the Adventure games is beaten in tests by a bot or solver
  with a level 1 hero. All casino options return 90-97%.
- The games were built in parallel, not strictly in the order above, and the full
  suite ran after they were combined.

### Not verified

- No physical device: 60 fps, sound and haptics are unmeasured there.
- No people have playtested it. Star thresholds, difficulty and "under 5 minutes"
  come from bots and estimates.
- Early Sky Ruins levels take a bot 41-59 s, a little under the 60 s target.

# Rework

Plan and decisions: `PLAN_REWORK.md`. Hashes are the commit that finished the item.

- [x] 1. Git baseline (`f57a4a7`) and `PLAN_REWORK.md`
- [x] 2. Game counts from the registry (`f479ae2`)
- [x] 3. Seven-day chip refill (`37978b5`)
- [x] 4. Casino result pop-up and session summary (`7170150`)
- [x] 5. Casino games: Dice Duel (`7332cd6`), Matchday (`9901ad0`)
- [x] 6. New games: Lantern Drift (`0f74966`), Rain Window (`10ec39e`), Signal Watch (`aeee66a`), Quick Count (`62fce95`), Trail Recall (`3973a6c`), Tone Pairs (`7af62db`), Gem Swap (`c531dde`), Laser Mirrors (`673890c`)
- [x] 7. Old Adventure removed, saves migrated (`55cae87`)

## Adventure rework

- [x] Shared layer (`ceb10b6`)
- [x] Pixel Quest (`28b43b8`)
- [x] Hollow Blade (`8993b08`)
- [x] Star Courier (`d7da432`)
- [x] Knight Brawl (`97544b9`)
- [x] Mine Runner (`be5a65e`)
- [x] Pixel Rally (`3028f44`)
- [x] Shadow Step (`ca75b1a`)
- [x] Tiny Saga (`2e537fa`)
- [x] Trophy Hall and epilogue (`362964e`)

## Finish

- [x] 9. Achievements, Daily Mix, missions (`362964e`)
- [x] 10. Polish, final tests, docs (the commit `chore: complete rework`)

## Rework summary

- 48 games, exactly eight in each category; every count in the app comes from the registry.
- Adventure is eight new campaigns: 240 stages, 48 bosses and rivals, stories with endings, and post-game modes.
  Trophy Hall, a last story after all eight endings, golden cartridges, 25 Adventure awards.
- Eight new Calm, Focus, Memory and Play games; Dice Duel and Matchday in the Casino.
- Daily Mix uses any unlocked Adventure stage. Casino is in no mix, mission or streak.
- Saves moved to schema 4. Old gold and stars became coins; everything else was kept.

### Decisions worth knowing

- Dice Duel: Small and Big pay even money less 1 chip per started 25 bet. True even money returns 97.2%,
  above the 97% limit.
- `sensors_plus` was added for tilt steering in Pixel Rally. It is a setting; the wheel on the screen always works.

### Checked

- Tests play the real rules of the campaigns with bots or searches, and calculate and simulate all casino odds.
- iPhone 17 Pro simulator: an old save upgraded, home, Adventure shelf, Trophy Hall, the start of Pixel Quest with
  two-finger controls, one round of Dice Duel. The Android release APK builds without the INTERNET permission.

### Not checked

- No physical device or Android emulator: 60 fps, sound, haptics and tilt are unconfirmed.
- The other seven campaigns were seen as rendered frames and played by bots, not by hand.
- No people have playtested it. Difficulty and target times come from bots.

# Depth upgrade

Branch `feature/depth-upgrade`, from `main`. Plan: `PLAN_DEPTH.md`. `main` was clean, so no snapshot commit was needed.

- [x] 1. Branch and `PLAN_DEPTH.md` (`2252f09`)
- [x] 2. Difficulty, Worlds, modifiers, save format 5, World map (`e4339d8`)
- [x] 3. The 32 level games (`3592803`)
  - [x] Pixel Pairs (`a876848`)
  - [x] Number Hunt (`4510761`)
  - [x] Grid Recall (`768dc36`)
  - [x] Echo Tones (`4b7ae58`)
  - [x] Tone Pairs (`5c90fd1`)
  - [x] Trail Recall (`182a671`)
  - [x] Market List (`730a021`)
  - [x] Room Shift (`53639d3`)
  - [x] N-Back Blocks (`6aafdb7`)
  - [x] Color Clash (`abcec0d`)
  - [x] Arrow Flanker (`b921a9c`)
  - [x] Go / No-Go (`66031a8`)
  - [x] Signal Watch (`0c26e50`)
  - [x] Quick Count (`d0b262b`)
  - [x] Odd One Out (`b7ff1a3`)
  - [x] Steady Path (`dcb53ad`)
  - [x] Breath Orb (`d42d98f`)
  - [x] Sand Garden (`d4464f0`)
  - [x] Tidy Up (`19b8319`)
  - [x] Pixel Paint (`4c17d75`)
  - [x] Slide 15 (`29800a2`)
  - [x] Light Flip (`2bcd8e6`)
  - [x] Pipe Flow (`22a99dc`)
  - [x] Laser Mirrors (`6ab9767`)
  - [x] Crate Push (`ba9269e`)
  - [x] Gem Swap (`e0c0dca`)
  - [x] Bubble Pop (`f55436d`)
  - [x] Koi Pond (`e0ed660`)
  - [x] Lantern Drift (`bd96fd7`)
  - [x] Rain Window (`761950c`)
  - [x] Brick Bounce (`05f9110`)
  - [x] Block Drop (`a3262c8`)
- [x] 4. Endless, Daily tab, Weekly Gauntlet, mastery, Hard Mode (`3592803`)
- [x] 5. Adventure: Master Quest, Time Trials, ghosts, Challenge Rooms, daily (`01468f2`)
  - [x] Shared modes, rules, mirror, ghosts (`6531dbf`)
  - [x] Quest: Pixel Quest (`78b3863`)
  - [x] Blade: Hollow Blade (`831a858`)
  - [x] Star: Star Courier (`590bee4`)
  - [x] Brawl: Knight Brawl (`de0603b`)
  - [x] Runner: Mine Runner (`d5d7ce6`)
  - [x] Rally: Pixel Rally (`26d2ba2`)
  - [x] Shadow: Shadow Step (`01468f2`)
  - [x] Saga: Tiny Saga (`c396d06`)
- [x] 6. Casino tables raised to 15 (`371c25b`)
- [x] 7. Polish, final tests, docs (the commit `chore: complete depth upgrade`)

## Branch summary

`feature/depth-upgrade`: 47 commits on top of `main` (`ce2df16`), which was not touched. Nothing was merged or pushed.

- **Calm, Focus, Memory, Play:** 200 generated levels per game in ten Worlds with Gates and modifiers, Hard Mode, Endless
  Run, Daily Challenge, Weekly Gauntlet, mastery ranks with badges. Crate Push keeps its old levels as "Classic", Pixel
  Paint its pictures as "Gallery".
- **Adventure:** Master Quest with its own stars and ending, time trials with medals and a best-time board, 20 Challenge
  Rooms per game, a stage of the day; ghosts in Pixel Quest, Pixel Rally and Mine Runner. The campaigns are the same.
- **Casino:** 15 tables per game. The bankroll code is unchanged.
- **Saves:** format 5. Stars, coins, chips and campaign progress are kept.
- **Fixed on the way:** Pixel Quest and Hollow Blade could crash when a shot took the last heart (also in `main`).

### Decisions worth knowing

- Mine Runner time trials: gems make Tilly faster, because every clean run would otherwise take the same time.
- Star Courier: silver and bronze lie close to gold, because its routes scroll at a fixed pace.
- The three Casino awards for "all 6 tables" now read "6 tables", so nobody loses one.

### Known, left as it was

- Hollow Blade: fetching the shard of room `e` with the grapple strands the hero until the hearts are gone; the
  boomerang from the water's edge is the safe way. Sir Weathervane's listed weakness, the boots, does nothing.

### Not checked

- Nobody has played the new levels, Master stages or rooms by hand. Difficulty and gold times come from bots, which
  react at once.
- iPhone 17 Pro simulator: only an old save upgraded, the Daily tab, the start of one daily level and a World map. No
  physical device and no Android: frame rate, sound, haptics and tilt are unconfirmed.

To merge after testing:

```bash
git switch main && git merge --no-ff feature/depth-upgrade
```
