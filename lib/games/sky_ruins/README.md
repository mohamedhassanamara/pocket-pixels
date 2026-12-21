# Sky Ruins (Adventure)

A side-scrolling run through floating ruins: run, jump, double-jump, slide down
walls and kick off them. Collect gems, hop over spikes, land on grumblestones
and reach the glowing door.

- `sky_ruins_templates.dart`: 16 hand-made pieces as string grids, each with a
  hardness of 0-3. `sky_ruins_level.dart` joins 10 to 17 of them (some mirrored)
  between a start and an exit pad.
- `sky_ruins_body.dart`: movement constants and physics at a fixed 120 steps a
  second. `sky_ruins_world.dart`: gems, spikes, foes, hearts, door.
- A double jump rises 4 rows and clears 5 columns on the flat.
- 3 hearts (4 from 20 HP, 5 from 32 HP). Spikes, foes and falls cost one; a fall
  returns the hero to the near side of the piece. Level ends after 4:30.
- Speed adds a little running speed, defence a longer safe time after a bump,
  attack makes landing on foes more forgiving.
- Stars: 3 for at least 90% of the gems, 2 for at least 60%, 1 for the exit.
- Story key: `gemsPct`, the share of gems that opens the door.

Adding a piece: keep the first and last two columns plain ground. The tests in
`test/games/sky_ruins_reach_test.dart` check that it can be crossed both ways
with every gem, by a tile graph and by the real physics.
