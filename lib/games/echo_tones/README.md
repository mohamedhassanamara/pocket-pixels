# Echo Tones (Memory)

Four pads, each with its own colour, shape (circle, triangle, framed square,
cross) and chime. WATCH: the pads play a sequence. YOUR TURN: tap it back.
Each cleared round adds one note until the level's target length is repeated.
A wrong pad costs one of 3 lives and replays the same round; losing all lives
fails the level.

**Difficulty curve:** target length 3 → 14 over the 30 levels; the first round
starts at `max(2, target − 7)` notes. Notes speed up from 0.55 s on / 0.2 s gap
to 0.3 s / 0.1 s. Never three identical pads in a row.

**Stars:** 0 mistakes → 3, 1 → 2, 2 → 1. Stat `sequence` = longest round
repeated correctly.

**Difficulty mapping:** difficulty 0 → 1 is the curve above; Hard Mode and Endless go on to 17
notes and 0.24 s per note.

**Valid by construction:** any sequence of pads can be repeated.

**Modifiers:** swift (faster playback), marathon (starts three notes shorter, so more rounds),
reverse (tap from the last note to the first, with a quarter fewer notes), sharp, negative.

**Variety:** neighbouring levels never share a style (`LevelConfig.vary`): five kinds of melody
(`EchoTune`: free, steps, refrain, mirror, duet).
