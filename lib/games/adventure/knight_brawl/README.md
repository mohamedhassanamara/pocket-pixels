# Knight Brawl

A belt-scroller with two lanes. Sir Pom wants the recipe of the town stew back.

| File | What it holds |
|---|---|
| `brawl_streets.dart` | The library of street blocks (nine cells in two lanes, plus waves) and the thirty routes |
| `brawl_sim.dart` | The rules: combos, grabs and throws, weapons, crates, traps, seven kinds of rascals, waves |
| `brawl_boss.dart` | Nine attacks, six more for the Master Quest, and the six boss plans that mix them |
| `brawl_extras.dart` | Master Quest upgrades and traps, gold times, the twenty challenge rooms |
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

## Master Quest, time trials, challenge rooms

Everything here hangs on `run.master`, `run.options` and `run.from`; the campaign never sees it.

- **Master Quest:** `kUpgrades` says what each kind of rascal turns into, `kMasterTricks` which new attack each boss has in
  both halves (rolls, broadside, roots, pincer, juggle, sour). `addMasterTraps` puts more traps on the street, always at
  the same places and never so that both lanes are closed. Bosses warn for 35 and 29 steps instead of 46 and 38.
- **Time trials:** `kBrawlGold` is measured with `BrawlBot` (`test/games/adventure/knight_brawl_bot.dart`), which plays fairly
  and skips the crates. After changing a street or a rascal, run the extras test: it says when a time is out of reach.
- **Challenge rooms:** counters for rules are in `BrawlSim.counts` (specials, jumps, kicks, punches, heavies, grabs, throws,
  knees, bowled, beaten, crates, snacks, weapons, pages, lanes). A counter that never moved is simply missing.
