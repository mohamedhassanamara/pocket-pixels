# Tone Pairs (Memory)

Pair matching by ear. All bells look the same; tap one to hear its note, then find the other
bell with that note. Notes are made by the synth.

**Difficulty curve:** 3 pairs at level 1, one more every five levels up to 8. The notes move
closer: 5 semitones apart at first, then 4, 3, 2 and finally a single semitone.

**Accessibility:** the HINTS button shows a small pitch bar on ringing and found bells. It
starts switched on in shape mode and whenever sound effects are off, so the game can be
played without hearing it. Using it costs nothing.

**Stars:** up to 2 turns per pair = 3, up to 3 = 2, otherwise 1.

**Difficulty mapping:** `tier` (difficulty × 29) picks pairs and distance. From tier 18 (World 6)
every second level hides two *odd bells* that have no partner. Star limits shrink to 80% at the end.

**Valid by construction:** every note is dealt twice, odd bells once, all notes at least the
stated distance apart.

**Modifiers:** swift (bells close sooner), decoys (two odd bells), sharp, sway, negative.

**Variety:** neighbouring levels never share a style (`LevelConfig.vary`): deep, middle and small
bells; few bells also change their number of columns.
