# Matchday (Casino)

Bet on three matches between fictional teams, then watch short top-down simulations.

**Bets per match:** home win / draw / away win, over / under 2.5 goals, both teams to score
yes / no, and twelve exact scores. Any number of bets per round.

**Model.** Average goals = base (home 1.5, away 1.2) x attack / defence x form x a small
luck of the day. Goals of each side follow a Poisson distribution cut off at 7 and scaled to 1.
All chances come from that score table.

**Odds.** `floor(0.97 / chance)` in steps of 0.1, payouts rounded down to whole chips. A
fixture is drawn again until every one of its 19 bets returns 90-97% at every stake. That happens before
betting and never looks at the player.

**Match film.** The score is drawn first. `MatchFilm` spreads the goals over 90 minutes and
arranges passes, saves and shots around them with a separate generator. 24 seconds per
match, or skip straight to the result.

**Season table.** Counts results since the app was opened. Cosmetic.
