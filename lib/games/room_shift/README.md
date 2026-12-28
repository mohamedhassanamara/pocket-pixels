# Room Shift (Memory)

A furnished room is shown for a few seconds. The lights go out, and when they
come back some things have moved, swapped or vanished. Tap every change.

**What counts as a change** is one entry in `RoomRound.changes`:

- *Moved:* a thing stands in a place that was empty. Its new and its old place
  both count; tapping either finds the change.
- *Swapped:* two things traded places. Tapping either finds it, as one change.
- *Vanished:* a thing is gone. Tap the empty place where it was.

No object appears twice in a room, things never leave their wall or floor, and
no place belongs to two changes. Every other place is exactly as before, so a
tap there is a miss (counted once per place).

A round ends when all changes are found, after 3 misses, or after 30 s; anything
left is then shown. A level therefore takes 3 to 4 minutes at the very most.

**Difficulty curve:** things in the room 4 → 14, look time 6 s → 4.5 s, rounds
3 / 4 / 5 (levels 1, 11, 21), changes per room 1 / 2 / 3 / 4 (levels 1, 7, 16,
25). Swaps start at level 5.

**Shape mode:** nothing changes; every object has its own outline shape.

**Stars:** mistakes = misses + changes not found. At most 1: 3 stars, at most
one per round: 2, otherwise 1. Finding fewer than half of all changes does not
clear the level.

**Difficulty mapping:** `tier` (difficulty × 29) stands for the level numbers above; Hard Mode and
Endless reach 16 things and 5 changes. From difficulty 0.5 (World 5) three stars forgive nothing.

**Valid by construction:** the generator applies the changes itself and lists each one.

**Modifiers:** swift (less time to look), decoys (three more things), marathon (one more room),
sharp, negative.

**Variety:** neighbouring levels never share a style (`LevelConfig.vary`): five cases (`RoomCase`:
mixed, movers, thief, traders, removal) and rooms with bare walls, bare floors or neither.
