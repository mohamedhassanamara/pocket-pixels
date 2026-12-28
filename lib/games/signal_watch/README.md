# Signal Watch (Focus)

A vigilance task. A hand sweeps a radar scope and lights up one blip at a time; tap
anywhere for the double diamond and let every other shape go. Targets differ from decoys by
outline, never by colour alone.

**Difficulty curve:** a round lasts 30 s at level 1 and 85 s at level 30, targets fall from
34% to 9% of the blips, the answer window from 1.5 s to 0.85 s, and decoy shapes grow from
one to four.

**Stars:** (hits - half the false alarms) / targets: 95% = 3, 80% = 2, 55% = 1.

**Difficulty mapping:** the numbers above follow the difficulty; Hard Mode and Endless stop at
90 s, 8% targets and a 0.8 s window. From tier 10 (World 4) any of the five shapes can be the
wanted one; the top bar shows it.

**Valid by construction:** one target in each equal stretch, one blip at a time.

**Modifiers:** swift (shorter window), decoys (all four other shapes), sway, sharp, negative.

**Variety:** neighbouring levels never share a style (`LevelConfig.vary`): five tracks for the blips
(`SignalTrack`), other decoys from level to level, and the wanted shape changes at every level from
tier 10.
