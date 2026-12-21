# Rework plan: 48 games, eight full Adventure campaigns, new Casino rules

Follows the build order of the rework brief. One game at a time; `tool/check.sh`
(format, `flutter analyze`, the full `flutter test`) must pass before every commit.
Progress and commit hashes are in `PROGRESS.md` under "Rework".

## Areas

| Part | Where |
|---|---|
| Live game counts | `lib/games/game_registry.dart`, splash, home, category, about |
| Chip rules | `lib/casino/bankroll.dart`, `bankroll_service.dart`, `lib/casino/casino_widgets.dart` |
| Result pop-up, session summary | `lib/casino/result_dialog.dart`, `casino_table.dart`, `game_shell.dart` |
| New casino games | `lib/games/dice_duel/`, `lib/games/matchday/` |
| New level games | `lib/games/{lantern_drift,rain_window,signal_watch,quick_count,trail_recall,tone_pairs,gem_swap,laser_mirrors}/` |
| Adventure | `lib/games/adventure/shared/` and `lib/games/adventure/<game_id>/` |

`lib/adventure/` and the six old Adventure games are deleted in step 7.

## Adventure architecture

- `CampaignGame extends MiniGame`: six `WorldSpec`s of four stages and a final
  stage, cutscene data, a map, a post-game, and `buildStage`. It is registered like any
  other game, so counts, stats and Daily Mix need no special list.
- A campaign has its own save object in the profile (`CampaignProgress`): per stage
  stars, best time, secrets and collectibles; per game cleared flag, bosses beaten,
  post-game records and a small free-form map for game-specific state (items, party, garage).
- `CampaignShell` runs a stage: intro cutscene, HUD, pause, checkpoint restart, boss
  dialogue, results, ending, credits, THE END.
- Shared code is limited to: fixed-step loop, tile collision, camera, input overlay,
  cutscene and dialogue player, checkpoints, effects, progress. Each game owns its engine,
  data, sprites, music and tests.
- Each engine is a pure Dart simulation stepped at 60 Hz. Rendering and input sit on
  top, so tests play stages with simulated input.
- Music: loops are note strings rendered by the runtime synth. No audio files.

## Saves

- Schema 3 (chips): keeps the balance; drops the refill fields; adds `bankruptAt`. A balance
  of 0 without a time starts its seven days at the moment of migration.
- Schema 4 (Adventure): drops `hero`, `story` and the records of the six old games, adds
  empty campaigns, pays the one-time coin gift and sets the notice flag.

## Decisions

- **Sticking at a few chips.** Payouts can leave 1-9 chips, below the normal minimum bet
  of 10 yet not 0, so no timer would ever start. Pixel Slots and Scratch & Win pay whole
  multiples, so with fewer than 10 chips they accept a 1-chip bet with the same odds.
  Every positive balance is therefore playable somewhere, and nothing is ever topped up.
- **Reset progress keeps the chips and the timer.** Otherwise a reset would be a hidden
  refill, which the new rule forbids.
- **Clock changes:** `bankruptAt` never moves. Before `bankruptAt` the countdown shows the
  full 7 days. A clock set forwards is trusted, as the brief says to use the device clock.
- **Play again** repeats the same stake and choice. Derby and Matchday have new odds
  every round, so there it opens the next field or card with the stake and bet type
  kept, and the player confirms after seeing the odds.
- **Small and Big in Dice Duel** at true even money return 97.2%, above the 97% limit. They pay
  even money less 1 chip per started 25 bet (92.4-95.3%).
- **Matchday pays whole chips**, rounded down, and the RTP check covers every stake.
- **Session summary** covers one visit to a game, including several tables in a row, and is
  skipped if no round was played.
- **Pop-up buttons after a table goal is settled:** "Table result" replaces "Play again" and
  "Change bet", because that table is over.
- **A table goal** is judged after the pop-up closes, so the last round is never cut off.
- **Partial returns** (payout above 0 but below the stake) are headed LOSS with "Returned 50 of 100".
- **Registry test:** the "exactly 8 per category" check is switched on per category as each
  one is completed, because the build order removes the old Adventure games before the new
  ones exist. It covers all six at the end.
- **"Clear, all secrets, target time or no hit"** are the three stars of a campaign stage:
  one star each, collected over any number of runs.
- **Adventure gift:** old gold / 2 plus 5 coins per old Adventure or story star, at least 25 and at most
  1,500, only for players who had played Adventure.
- **Old achievements** already earned stay unlocked and listed as "retired"; retired ones
  that were never earned disappear, since they can no longer be earned.
- **Adventure XP** follows the normal per-star rules; there are no hero levels.
- **Originality:** names, characters, maps and tunes are made for this app. Star Courier etc.
  share only genre conventions with older games.
