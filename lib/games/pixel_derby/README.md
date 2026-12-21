# Pixel Derby (Casino)

Six horses, a new field every race. Bet WIN (1st), PLACE (top 2) or SHOW (top 3).

**Odds model.** Each horse has a hidden strength. The order is drawn Plackett-Luce style:
first place with chance `strength / total`, then the same among the horses left.
`DerbyModel.chances` adds up all ordered podiums, so win, place and show chances are exact.

**Payouts.** Each bet pays the largest multiple of 0.2 that keeps its RTP at or under 97%.
`DerbyField.generate` redraws the strengths until all 18 bets land in 90-97%, every bet can
make a profit and at least one horse is 6/1 or longer. This happens before betting and never
looks at the player. Steps of 0.2 mean 10, 25 and 50 all pay whole chips, so RTP is the
same for every stake.

**Form** is three practice runs of the same field, drawn like the race. The slip shows the
real chance of the chosen bet.

**Race.** `DerbyFlame` replays a `DerbyMotion` built from the drawn order: a shared pace,
slow personal surges that fade out by 85% of the track, and a small finishing gap per place.
About 20 s, or 5 s at 4x. Nobody changes places after the 85% mark.

**Stats.** `derbyOutsider: 1` when a WIN bet at 6/1 or longer came in.

**Tables.** See `DerbyTables`; pass rates are simulated in `test/games/pixel_derby_test.dart`.
