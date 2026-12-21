# Lucky Wheel (Casino)

Bet on one of five colours (each with its own symbol) or on a multiplier, then spin.

**Odds model.** 25 equal segments. `WheelStop.draw` picks the segment and an even
spot inside it before anything moves.

| Bet | Segments | Total return | RTP |
|---|---|---|---|
| Any colour | 5 of 25 | x4.8 | 96% |
| x2 | 12 of 25 | x2 | 96% |
| x3 | 8 of 25 | x3 | 96% |
| x6 | 4 of 25 | x6 | 96% |
| x24 | 1 of 25 | x24 | 96% |

Returns are stored in fifths of the bet, so 10, 25 and 50 all pay whole chips.

**Spin.** Constant friction `f`; travel `d` is three full turns plus the way to the
drawn spot; launch speed is `sqrt(2fd)`, so the wheel stops exactly there (about 4 s).
Reduce motion uses one turn.

**Tables.** See `WheelTables`; pass rates are simulated in `test/games/lucky_wheel_test.dart`.
