# Scratch & Win (Casino)

Pick a theme, buy a card for the bet, rub off the foil. Three alike pay.
A cell opens once half its foil is gone; after 7 of 9 cells the rest open on their
own. REVEAL opens everything.

**Model:** the prize is drawn when the card is bought, from a fixed table of 10,000
equally likely tickets (`ScratchTheme.prizes`). The card is printed afterwards and
shows exactly that prize.

- **Prize card:** the prize picture sits on three random cells; the other six are
  random pictures, none of them three times.
- **Card without a prize:** all nine cells are drawn uniformly from the theme's eight
  pictures, and the whole card is redrawn if any picture appears three times. So every
  card without a trio is equally likely. Nothing is arranged to look close to a win.
  Nine cells and eight pictures always give at least one pair; pairs mean nothing, and
  the odds screen says so.

| Theme | Prizes (x card price) | Cards with a prize | RTP |
|---|---|---|---|
| Garden | 2 3 4 5 8 10 20 50 | 27.00% | 93.0% |
| Ocean | 2 3 5 8 10 20 40 100 | 21.20% | 93.0% |
| Space | 2 5 8 10 20 50 100 250 | 14.36% | 93.5% |

Prizes are whole card prices, so the RTP is the same for 10, 25 and 50 chips.

**Tables:** 6 to 20 cards. Tags: `win_<theme>`, `x5plus`, `x8plus`.
