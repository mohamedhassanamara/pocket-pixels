# Dice Duel (Casino)

Place chips on any number of spots, then roll three dice.

| Bet | Wins on | Total return | Exact RTP |
|---|---|---|---|
| Small / Big | total 4-10 / 11-17, no triple (105 of 216) | 19, 49, 98 for bets of 10, 25, 50 | 92.4-95.3% |
| Any double | exactly two alike (90) | x2.2 | 91.7% |
| Any triple | three alike (6) | x34 | 94.4% |
| One triple | that triple (1) | x200 | 92.6% |
| Total 4/17, 5/16, 6/15, 7/14 | 3, 6, 10, 15 | x68, x34, x20, x13.6 | 92.6-94.4% |
| Total 8/13, 9/12, 10/11 | 21, 25, 27 | x9.6, x8, x7.6 | 92.6-95.0% |
| One number | shows on 1, 2 or 3 dice (75, 15, 1) | x2, x3, x4 | 92.1% |

**Small and Big** at true even money would return 97.2%, above the app's 97% limit, so a
fee of 1 chip per started 25 bet is taken from the win.

The roll is drawn from the table's `SeededRng` before anything moves. Tumbling faces come
from a second generator and are decoration only.
