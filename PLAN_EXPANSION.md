# Expansion plan: 36 games, Adventure and Casino

Adds 16 games, two categories, Story Mode and a virtual-chip arcade to the
existing app. Existing games, patterns and rendering rules stay as they are.

## What is added

| Area | Where |
|---|---|
| Part A games | `lib/games/{odd_one_out,koi_pond,room_shift,pipe_flow}/` |
| Adventure games | `lib/games/{dungeon_dash,sky_ruins,boss_duel,tactics_camp,arrow_ranger,rune_gate}/` |
| Casino games | `lib/games/{pixel_slots,mega_reels,pixel_derby,lucky_wheel,plinko_drop,scratch_win}/` |
| Hero, gear, gold | `lib/adventure/hero/`, camp and hero screens in `lib/adventure/screens/` |
| Story Mode | `lib/adventure/story/` (data, state, dialogue, map, credits) |
| Casino foundation | `lib/casino/` (bankroll, tables, odds, shared table UI) |

## Existing files that change

- `games/game_contract.dart`: `adventure` and `casino` categories; `LevelConfig.mission`
  carries an optional story objective.
- `games/game_registry.dart`: 16 lines, in category order.
- `games/shared/`: `GameScope` gains `hero` and `bankroll`; the shell learns story
  missions and casino tables; results show gold, hero XP, gear and chips.
- `progress/`: profile schema 2, migration, separate reward paths for Adventure,
  story and Casino.
- `meta/`: daily mix, missions, achievements, shop (reward-only cosmetics).
- `screens/`: home grid 2x3, category, level select, stats, settings, shop, awards.
- `main.dart`: only shared sprites and icons are rendered at startup; each game's
  sprites are rendered when it opens.

## Data migration (schema 1 to 2)

Version 2 adds `hero`, `story` and `bankroll` objects plus two settings. The step only
adds keys and never touches existing ones. `test/fixtures/save_v1.json` was written by the
version-1 code and the test checks that every original value survives.

## Decisions

- **Story missions** are a `StoryMission` on `LevelConfig` (objective text plus a small
  parameter map). Games read it; standalone play is unchanged. Story results are stored
  per node and do not touch a game's own 30 levels.
- **Class choice** appears the first time the Adventure hub opens, so players who only
  want the other categories are not stopped. Until then the hero is a Knight.
- **Balance:** every level is beatable with a level 1 hero and starter gear. Gear helps,
  it is never required.
- **Gear drops are fixed**, not random: known levels and chapters give known items.
- **Chapters** have 8 nodes (6 missions, one per Adventure game, and 2 dialogue scenes),
  then the chapter boss.
- **Casino rounds settle at once.** The bet and the payout are saved together when the
  round starts and the animation only reveals them, so quitting can neither lose chips
  nor undo a loss.
- **Casino randomness** uses `SeededRng` seeded from the clock per session, not the level
  seed. A fixed seed would replay the same results on every retry.
- **Net-chip missions count from the start of the table** ("finish 20 spins 200 chips
  up"), not from the total bankroll. With a large bankroll "have 1,200 chips" would
  already be done. Bets are capped at 50 chips.
- **"Reach 0"** means fewer chips than the smallest bet, otherwise a player with 5 chips
  would be stuck without a refill.
- **Casino is outside every other system:** no coins, gold, streak, mission progress or
  general level/star awards. The first completion of a table gives a flat 15 XP.
- **Casino awards and reward frames** are hidden with the category.
- **"No near-misses faked":** reels, wheels and cards draw their visuals from the same
  RNG draw that decides the payout.
