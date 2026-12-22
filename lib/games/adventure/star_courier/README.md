# Star Courier

A vertical shooter. Juno flies through six sectors to fetch the stolen mail.

| File | What it holds |
|---|---|
| `star_waves.dart` | The wave library (strips nine columns wide) and the thirty routes; the glyph table is at the top |
| `star_sim.dart` | The rules: ship, three weapons, bombs, multiplier, eight kinds of creatures, checkpoints |
| `star_boss.dart` | Nine attacks and the six boss plans that mix them |
| `star_artist.dart`, `star_sprites.dart` | Drawing |
| `star_story.dart` | Worlds, story, music, post-game; target times follow from the length of a route |

**Add a wave:** put twelve rows into `StarWaves.all` under a new letter. The lowest row
comes first. Leave a way through: `star_courier_test.dart` looks for one. Capital letters
hold exactly one parcel; a normal route needs three of them, a boss route one.

**Add a boss attack:** add a value to `StarAttack`, run it in `_act` and end it with the
`open` mode. Bosses lose their outer parts first; that is the switch to phase two, in
which only the open core can be hit.
