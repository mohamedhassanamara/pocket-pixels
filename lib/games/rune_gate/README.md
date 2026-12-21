# Rune Gate (Adventure)

Walk the hero through the gate. Moves are single steps by swipe or pad; pushing,
turning a mirror and flipping a lever each count as one move. Undo (also takes
the move back) and restart are free, so a stuck position is never lost.

**Rules**
- Boulders and square mirrors can be pushed, never pulled, one at a time.
- Plates and levers belong to one of three groups, told apart by colour and by a
  mark (dot, cross, bars). Switching a group flips all of its doors. A plate and
  a lever of the same group cancel each other out.
- A door never shuts on the hero or on a stone standing in it.
- Lamps shine until something solid, a boulder or a shut door stops the light.
  Round mirrors turn when bumped, square ones slide. The hero does not block light.
- The gate opens while every crystal is lit. Without crystals it is always open.

**Levels:** 30 original hand-made maps in `rune_gate_levels.dart`, at most 11x11.
Ideas arrive one at a time: plates (1 to 3), levers (4 to 6), turning mirrors (7 to 11),
sliding mirrors (12 to 14), doormat and doorstop tricks (15 to 17), then mixes.
The shortest solutions grow from 8 to 55 moves.

**Solver:** `RuneSolver` is a breadth-first search over full positions using the same
`RuneRules.move` as the game. The test checks each stored optimum.

**Stars:** moves within optimum + max(4, optimum / 5) give 3 ("GOAL"), within
2 x optimum + 10 give 2, any other clear gives 1.

**Story keys:** `level` picks the map, `moves` is a move limit (never below the
optimum). Running out of moves ends the level as not cleared.
