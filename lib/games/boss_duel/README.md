# Boss Duel (Adventure)

One boss, five attacks. The floor lights up where the next attack lands; be
somewhere else when it does, then strike while the boss is dizzy.

| Code | Attack | Safe |
|---|---|---|
| `L` / `R` | one side and the middle | the other side |
| `S` | rolls along the floor | jump |
| `D` | drops on the middle | either side |
| `P` | both sides at once | stay put (or jump) |

- Bosses are data in `boss_data.dart`: HP, tell time, arena colours and attack
  patterns for three phases (above 66%, above 33%, below). Sprites are in
  `boss_sprites_*.dart`, drawn as left halves and mirrored where possible.
- Level `i` is boss `i % 10` at tier `i ~/ 10`. Bosses 10-15 only appear in
  Story Mode.
- Warnings start at 0.9 s or less and never drop below 0.42 s. A dodge lasts
  0.72 s, so any dodge made at least 0.2 s into the warning still counts.
- HP is multiplied by 1.4 / 1.8 / 2.2 and openings shrink with the tier.
- Attack adds strike damage, defence removes up to 3 per hit, speed gives
  slightly longer openings and faster swings. A potion heals half the hearts.
- The fight ends as a loss after 4:30 (the boss takes a tea break).
- Stars: 3 for at most 1 hit taken, 2 for at most 3, otherwise 1.
- Story keys: `boss` (0-15) and `tier` (0-2).
