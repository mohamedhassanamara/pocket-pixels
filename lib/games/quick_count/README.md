# Quick Count (Focus)

A crowd of animals flashes up for a moment. How many were of the kind shown at the top?
Pick one of four numbers; the crowd then comes back with the counted ones framed.

**Difficulty curve:** 6 to 24 animals, a flash of 2.4 s down to 1.1 s, 5 to 7 rounds.
Animals come in look-alike pairs (rabbit and mouse, cat and bear, duck and chick, frog and
turtle); the target's look-alike joins from level 9.

**Stars:** a right answer counts 1, one off counts a half: 95% = 3, 75% = 2, 50% = 1.

**Difficulty mapping:** the numbers above follow the difficulty (`tier` = difficulty × 29 for the
rounds and look-alikes); Hard Mode and Endless reach 28 animals and a 0.95 s flash.

**Valid by construction:** the answer is counted from the placed animals and is always one of the
four numbers.

**Modifiers:** swift (shorter flash), decoys (70% look-alikes), marathon (two more crowds), sharp,
fog.

**Variety:** neighbouring levels never share a style (`LevelConfig.vary`): six crowds (`CrowdShape`:
loose, herd, rows, ring, corners, checker); in one of three levels the same animal is wanted all
through.
