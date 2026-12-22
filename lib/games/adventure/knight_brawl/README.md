# Knight Brawl

A belt-scroller with two lanes. Sir Pom wants the recipe of the town stew back.

| File | What it holds |
|---|---|
| `brawl_streets.dart` | The library of street blocks (nine cells in two lanes, plus waves) and the thirty routes |
| `brawl_sim.dart` | The rules: combos, grabs and throws, weapons, crates, traps, seven kinds of rascals, waves |
| `brawl_boss.dart` | Nine attacks and the six boss plans that mix them |
| `brawl_sprites.dart` | Heads and bodies; a `FighterLook` puts them together |
| `brawl_artist.dart` | Streets, and fighters: arms and legs are drawn from a `Pose` |
| `brawl_story.dart` | Worlds, story, music, target times, post-game |

**Add a block:** add a `Block` to `BrawlStreets.all`. With waves the view stops there until
all of them are beaten. Capital letters hold exactly one recipe page; a normal route needs
three of them, a boss route one.

**Add a rascal:** one head and one body in `BrawlSprites.foes`; its behaviour comes from
`kBruisers`. A new behaviour needs a row in `kRules` and a case in `_walk` and `_strike`.

**Add a boss attack:** add a value to `BrawlAttack`, choose the place to stand in `_walk`,
start it in `_begin`, run it in `_act` and end it with the `open` mode. Outside that mode a
boss takes a quarter of the damage.

Petra, the second hero, joins after the ending (`run.data['petra']`).
