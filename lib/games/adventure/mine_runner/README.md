# Mine Runner

An auto-runner. Tilly and her canary run down to the heart of a mountain that knocks.

| File | What it holds |
|---|---|
| `runner_tracks.dart` | The library of tunnel and rail pieces and the thirty routes; the glyph table is at the top |
| `runner_map.dart` | A route as columns; it can grow, for Endless Run and for bosses |
| `runner_hero.dart` | Movement: jump, slide, grapple, rails. Plain data that is cheap to copy |
| `runner_sim.dart` | The rules around it: hearts, pursuer, gems, fossils, checkpoints |
| `runner_boss.dart` | Eight attacks and the six boss plans that mix them |
| `runner_wardrobe.dart` | Outfits and carts for gems (looks only) |
| `runner_artist.dart`, `runner_sprites.dart`, `runner_story.dart` | Drawing, story, music |

**Add a piece:** put it into `RunnerTracks.tunnels` (or `rails`) under a new letter and use it
in a route. Capital letters and the digits 7 and 8 hold one fossil; a normal route needs
three of them, a boss route one. `mine_runner_reach_test.dart` searches every route for a
way without a hit and with all fossils, then plays that way in the real stage.

**Add a boss attack:** add a value to `RunnerAttack`, throw its `Hazard`s in `_act`, and show
in `RunnerArtist._sign` whether to jump or to slide.
