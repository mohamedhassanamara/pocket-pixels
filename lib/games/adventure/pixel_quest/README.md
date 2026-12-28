# Pixel Quest

A side-scrolling platformer. Dot the fox rings six bells to bring the colours back.

| File | What it holds |
|---|---|
| `quest_chunks.dart` | The chunk library: small tile grids that start and end on flat ground |
| `quest_stages.dart` | Every stage as an ordered list of chunks |
| `quest_map.dart` | Joins chunks into a map; the glyph table is at the top |
| `quest_hero.dart` | Running and jumping: coyote time, jump buffer, variable height, ice, sand, wind |
| `quest_sim.dart` | Stage rules: blocks, power, creatures, platforms, checkpoints |
| `quest_boss.dart` | Eighteen attacks (six only in the Master Quest) and the six boss plans that mix them |
| `quest_extras.dart` | Master Quest, gold times and challenge rooms, all as data |
| `quest_artist.dart`, `quest_sprites.dart` | Drawing |
| `quest_story.dart` | Worlds, story, music, target times, post-game |

**Add a chunk:** put a grid into `QuestChunks.all`. Rows may be short; the last row is
the ground. Use it in at least one stage.

**Add a boss attack:** add a value to `QuestAttack`, set it up in `_choose` and `_begin`,
run it in `_act` and end it with the `open` mode, in which the boss can be hit.

`pixel_quest_reach_test.dart` walks through every stage with the real movement code and
fails when the bell, a checkpoint or a star coin cannot be reached.
`pixel_quest_test.dart` proves that each boss attack can be dodged from three places.

**Master Quest:** made from the normal stages. `kMasterFoes` says what becomes of each
creature, `addMasterHazards` puts spikes on long flat ground and swaps some floors for
crumbling ones (the same ones every time), and `kMasterMoves` gives each boss one more
attack. Warnings are a quarter shorter.

**Time trials and challenge rooms:** `questGold` and `questRooms`. A room can start at a
checkpoint (`from`) or cut a few chunks out of a stage with `skip` and `take`; the other
options are listed there. `QuestBot` in `pixel_quest_bot.dart` plays the real stage on many
copies at once. It has to win every room under its rule, every Master stage without a hit,
and every trial a little faster than gold. After a change of a stage, measure the gold times again.
