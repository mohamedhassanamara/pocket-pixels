# Star Courier

A vertical shooter. Juno flies through six sectors to fetch the stolen mail.

| File | What it holds |
|---|---|
| `star_waves.dart` | The wave library (strips nine columns wide) and the thirty routes; the glyph table is at the top |
| `star_sim.dart` | The rules: ship, three weapons, bombs, multiplier, eight kinds of creatures, checkpoints |
| `star_boss.dart` | Nine attacks and the six boss plans that mix them, and one more attack per boss for the Master Quest |
| `star_extras.dart` | Master Quest upgrades, gold times, challenge rooms, the Master ending |
| `star_artist.dart`, `star_sprites.dart` | Drawing |
| `star_story.dart` | Worlds, story, music, post-game; target times follow from the length of a route |

**Add a wave:** put twelve rows into `StarWaves.all` under a new letter. The lowest row
comes first. Leave a way through: `star_courier_test.dart` looks for one. Capital letters
hold exactly one parcel; a normal route needs three of them, a boss route one.

**Add a boss attack:** add a value to `StarAttack`, run it in `_act` and end it with the
`open` mode. Bosses lose their outer parts first; that is the switch to phase two, in
which only the open core can be hit.

## Master Quest, time trials, challenge rooms

- **Master Quest:** `kFoeUpgrades` says what each creature gains, `kMasterAttacks` names the
  extra attack of each boss, and `StarExtras.harden` puts rocks, mines and single walls into
  empty rows of the route, the same ones every time. The way through and the parcels are checked
  on the harder routes too. The view mirrors the stage; the rules do not know.
- **Time trials:** the route comes down at a set pace (20 pixels a row, 36 a second) and only
  stands still for the captain or the boss. The clock therefore depends on how fast those are
  beaten and on not leaving creatures behind at the end. Gold in `starTrialGold` is the test
  pilot's time plus about 2 seconds on a route, and plus 6% on a boss stage.
  Silver and bronze lie closer than in the other campaigns (`trialSpread`).
- **Rooms:** `from` 1 starts at the checkpoint, 2 at the captain or the boss. Options: `weapon`,
  `power`, `bombs`, `hearts`, `quiet` (the gun is silent) and `to` (1 ends at the checkpoint, 2
  with the captain). Counters for rules: `bombs`, `beaten`, `missed`, `rocks`, `capsules`,
  `chain`. `star_courier_pilot.dart` in the tests wins every room.
