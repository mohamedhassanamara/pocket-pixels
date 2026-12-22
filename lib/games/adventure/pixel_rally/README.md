# Pixel Rally

A top-down racer. Kiki takes grandpa's tin car through six cups.

| File | What it holds |
|---|---|
| `rally_tracks.dart` | The thirty tracks: a line of pieces and a line of things on them; the glyph table is at the top |
| `rally_track.dart` | Turns the pieces into a middle line, places the things, and knows whether a track closes |
| `rally_car.dart` | Driving: the same rules for the player and every rival |
| `rally_driver.dart` | The rivals' tempers and how they decide. Index 0 is an autopilot for the tests |
| `rally_champion.dart` | Seven tricks and the six champions that mix them |
| `rally_sim.dart` | Race rules: laps, places, boxes, hazards, ghost, pace of the cups |
| `rally_artist.dart`, `rally_sprites.dart`, `rally_story.dart` | Drawing, story, music, target times |

**Add a track:** write its pieces so that the last one ends where the first begins, with a
straight at both ends of the line. `pixel_rally_test.dart` checks that it closes and never
crosses itself, that every rival finishes and that a good drive wins within the target.

**Add a trick:** add a value to `Trick`, act in `Champion._do` and pick its warning sign in
`RallyArtist._warn`. Rows of things must leave a gap; `_straight` keeps them out of bends.

Steering uses the shared wheel; with "Tilt to steer" in the settings it follows the phone.
