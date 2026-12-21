# Mega Reels (Casino)

Five reels of three rows, 9, 15 or 20 lines. The bet is the total for the spin and is
shared by the chosen lines. Three or more alike from the left reel pay.

**Model:** each reel is a fixed strip of 20 symbols (`MegaModel.strips`); a spin draws
one uniform, independent stop per reel, and the window shows the strip's neighbours.
A paid spin and all its free spins are drawn before the reels move and form one
`RoundOutcome`.

- **Line pays** are in shares of `bet / lines`. The shares of one spin are added up and
  rounded down to whole chips once: `shares * bet ~/ lines`.
- **WILD** is on reels 2 to 5 and fits any symbol except the gift.
- **Gifts** count anywhere: 3, 4 or 5 pay 2, 5 or 20 bets and start 8 free spins
  (chance 2.66%, about 1 in 38).
- **Free spins** use the same strips, lines and bet; line prizes are doubled before
  rounding. Gifts do nothing there, so the bonus never grows.

**RTP** (`MegaOdds`), exact by linearity of expectation:

    RTP = line prizes of a paid spin + gift prizes + P(bonus) x 8 x line prizes of a free spin

Rounding acts on the sum of all lines, so the first and last part use the full
distribution of that sum over all 3,200,000 reel positions. The count walks the reels
left to right and skips ahead once no line is alive. Gift chances multiply per reel.

| Lines | Bet 10 | Bet 25 | Bet 50 | Spins with a line |
|---|---|---|---|---|
| 9 | 94.52% | 95.74% | 96.12% | 31.9% |
| 15 | 94.45% | 95.68% | 96.06% | 45.9% |
| 20 | 95.52% | 95.95% | 96.31% | 56.8% |

Many line prizes are smaller than the bet. They are shown as plain "PAYS n" and never
counted or coloured as wins. The odds screen shows the lowest RTP per line count and
lists all nine.

**Tables:** 8 to 30 spins of about 2 seconds. Tags: `four` (4 or 5 in a row), `wild`,
`free`. SPEED: FAST runs everything three times as fast.
