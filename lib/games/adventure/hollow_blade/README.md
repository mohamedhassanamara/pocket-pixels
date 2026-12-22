# Hollow Blade

A top-down action-adventure. Wren carries a glass sword that hums, through six keeps.

| File | What it holds |
|---|---|
| `blade_rooms.dart` | The room library (13 by 11 tiles each) and all 30 wings; both glyph tables are at the top |
| `blade_map.dart` | Joins rooms into a wing: doors, keys, shards, what a shut door waits for |
| `blade_sim.dart` | The rules: sword, shield, dash, six tools, puzzles, creatures, checkpoints |
| `blade_boss.dart` | Nine attacks and the six boss plans that mix them |
| `blade_artist.dart`, `blade_sprites.dart` | Drawing |
| `blade_story.dart` | Worlds, story, music, target times, post-game |

**Add a room:** put a grid into `BladeRooms.all` under a new letter. Keep the middle of
each wall free that has a door. A room is solved when all its plates, switches, torches
and orbs are done, or, without any of these, when its creatures are beaten.

**Add a boss attack:** add a value to `BladeAttack`, place the boss in `_choose`, aim in
`_aim`, run it in `_act` and end it with the `open` mode, in which the boss can be hit.
`weakTo` is the tool that opens a boss early when it hits during the warning.

`hollow_blade_map_test.dart` proves for each wing that keys fit locks in any order, that
block puzzles can be solved, and that every shard can be fetched once all tools are owned.
`hollow_blade_test.dart` walks through every wing with the real movement code and proves
that each boss attack can be dodged.
