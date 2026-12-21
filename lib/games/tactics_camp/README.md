# Tactics Camp (Adventure)

Turn-based battles on a 6x6 meadow. The hero, Moss (sturdy turtle) and Zuzu
(owl, range 3, flies over rocks and mud) face 2 to 5 foes.

**A turn:** every friend may move once and then hit once. Tap a friend, a dotted
tile, then a foe with a crosshair. The white part of a foe's bar is what the hit
takes. BACK undoes the last move until somebody hits. Tapping a foe shows the
tiles it can reach. The turn ends with END TURN or when all friends have hit.
The hero's potion heals half of the hearts and is free.

**Damage** is fixed: attack minus block, minus 1 if the target is in a bush,
at least 1. Rocks block walking, mud costs 2 steps.

**Hero stats** (points above the starter range count half): HP, ATK, DEF / 2 as
block, 4 steps with SPD 5 or more, else 3. Range is 1 for the Knight, 2 for the
Mage, 3 for the Ranger. Companions and foes grow with the level only.

**Foes:** Odd Sock (fast), Conehead (throws, range 3), Pillowpuff (tough) and Big
Kettle, who leads levels 10, 20 and 30 and is reported as a boss. A foe hits the
weakest friend it can reach, otherwise it walks closer.

**Generator:** a random camp is kept only if `TacticsBot` (looks one step ahead, no
potion) wins with all three starter classes under the mission's rules. Normal
levels end after 10 turns.

**Stars:** win 1, +1 if nobody napped, +1 for winning within par (the bot's middle
result + 1 turn).

**Story keys:** `turns` (win within N, at least 4 are given) and `safe` (a nap ends
the battle).
