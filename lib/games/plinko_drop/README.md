# Plinko Drop (Casino)

Pick low, medium or high risk and drop a chip through 8 rows of pegs into 9 slots.

**Odds model.** `PlinkoDrop.draw` takes one fair left/right choice per row before the
chip moves. The slot is the number of rights, so slot chances are binomial:
1, 8, 28, 56, 70, 56, 28, 8, 1 out of 256.

| Risk | Total return per slot (edge to middle) | RTP |
|---|---|---|
| Low | 4, 1.8, 1.2, 1, 0.4 | 95.3% |
| Medium | 12, 3, 1.2, 0.8, 0.2 | 94.8% |
| High | 32, 6, 0.8, 0.2, 0.2 | 94.2% |

Returns are stored in fifths of the bet, so 10, 25 and 50 all pay whole chips.

**Motion.** `PlinkoMotion` links the drawn pegs with gravity arcs. Only the bounce height
varies, from a separate generator; it cannot change the path. A test replays 5,000 drops at
different frame rates and checks each peg, side and final slot.

**Tables.** See `PlinkoTables`; pass rates are simulated in `test/games/plinko_drop_test.dart`.
