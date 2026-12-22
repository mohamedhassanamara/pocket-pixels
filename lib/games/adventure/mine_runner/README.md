# Mine Runner

An auto-runner. Tilly and her canary run down to the heart of a mountain that knocks.

| File | What it holds |
|---|---|
| `runner_tracks.dart` | The library of tunnel and rail pieces and the thirty routes; the glyph table is at the top |
| `runner_map.dart` | A route as columns; it can grow, for Endless Run and for bosses |
| `runner_hero.dart` | Movement: jump, slide, grapple, rails. Plain data that is cheap to copy |
| `runner_sim.dart` | The rules around it: hearts, pursuer, gems, fossils, checkpoints |
| `runner_boss.dart` | Eight attacks and the six boss plans that mix them |
| `runner_extras.dart` | Master Quest, gold times and challenge rooms, all as data |
| `runner_wardrobe.dart` | Outfits and carts for gems (looks only) |
| `runner_artist.dart`, `runner_sprites.dart`, `runner_story.dart` | Drawing, story, music |

**Add a piece:** put it into `RunnerTracks.tunnels` (or `rails`) under a new letter and use it
in a route. Capital letters and the digits 7 and 8 hold one fossil; a normal route needs
three of them, a boss route one. `mine_runner_reach_*_test.dart` searches every route for a
way without a hit and with all fossils, then plays that way in the real stage.

**Add a boss attack:** add a value to `RunnerAttack`, throw its `Hazard`s in `_act`, and show
in `RunnerArtist._sign` whether to jump or to slide.

**Master Quest:** nothing is drawn twice. `kMasterCreatures` swaps the creatures of a route
for quicker ones, `addMasterDangers` puts spikes, beams and barriers where the way was free
(the same ones every time), and `kMasterMoves` gives each boss one more attack, written down
as a `Volley`. Warnings are a quarter shorter.

**Time trials:** the way of a normal run always takes the same time. Against the clock gems
make Tilly faster (`dash` in `runner_sim.dart`), the speed fades slowly, and a bump takes it
all away. After a change of a route, measure `runnerGold` again.

**Challenge rooms:** `runnerRooms`. A room cuts a few pieces out of a route with `skip` and
`take`; the other options are listed there. `RunnerBot` in `mine_runner_bot.dart` has to win
every room, every trial in gold time, and the search has to find a way through every Master
stage.
