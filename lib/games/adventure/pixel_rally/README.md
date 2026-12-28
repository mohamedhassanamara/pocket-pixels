# Pixel Rally

A top-down racer. Kiki takes grandpa's tin car through six cups.

| File | What it holds |
|---|---|
| `rally_tracks.dart` | The thirty tracks: a line of pieces and a line of things on them; the glyph table is at the top |
| `rally_track.dart` | Turns the pieces into a middle line, places the things, and knows whether a track closes |
| `rally_car.dart` | Driving: the same rules for the player and every rival |
| `rally_driver.dart` | The rivals' tempers and how they decide. Index 0 is an autopilot for the tests |
| `rally_champion.dart` | Seven tricks and the six champions that mix them, and one more trick each for the Master Quest |
| `rally_extras.dart` | Master Quest rivals and tricks, gold times, challenge rooms, the Master ending |
| `rally_sim.dart` | Race rules: laps, places, boxes, hazards, ghost, pace of the cups |
| `rally_artist.dart`, `rally_sprites.dart`, `rally_story.dart` | Drawing, story, music, target times |

**Add a track:** write its pieces so that the last one ends where the first begins, with a
straight at both ends of the line. `pixel_rally_test.dart` checks that it closes and never
crosses itself, that every rival finishes and that a good drive wins within the target.

**Add a trick:** add a value to `Trick`, act in `Champion._do` and pick its warning sign in
`RallyArtist._warn`. Rows of things must leave a gap; `_straight` keeps them out of bends.

Steering uses the shared wheel; with "Tilt to steer" in the settings it follows the phone.

## Master Quest, time trials, challenge rooms

- **Master Quest:** `kMasterTempers` are the faster rivals, `kMasterTricks` the new trick of each
  champion, and `RallyExtras.harden` stands cones and puddles on empty straights. The view turns
  the picture and the wheel round; the track itself is not mirrored. That happens only in the
  Mirror Cup of the post-game, so nothing is ever mirrored twice.
- **Time trials:** a whole race against the rivals; third place or better is needed. Gold is the
  best time of the test drivers plus 5%. The ghost of the best race is drawn from its place and
  the direction of its nose in degrees (`ghostPose`). The Time Trial of the post-game keeps its
  own lap ghost.
- **Rooms:** `from` is the lap to start in (1 is the second, 2 the last). Options: `rivals`,
  `grip`, `item`, `meter`. Counters for rules: `boosts`, `pads`, `grass` (times off the road),
  `drifts`, `items`, `bumps`, `passed` (cars behind you). `pixel_rally_pilot.dart` in the tests
  wins every room with the wheel and the buttons.
