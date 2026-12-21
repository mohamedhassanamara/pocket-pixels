# Dungeon Dash (Adventure)

Turn-based floors on a 7x7 to 11x11 grid. Move by swipe or pad; walking into a
foe bonks it. After every hero turn the foes act. The middle button waits.

**Hero stats** (points above the starter range count half): HP is hearts, ATK
is damage per bonk, DEF / 2 is taken off every hit (minimum 1), and SPD sets
the free step: every `9 - SPD` turns (3 to 7) the foes skip a turn, shown by
the boot panel. A potion heals half of the hearts and costs no turn.

**Foes:** Blob (acts every other turn), Grumpcap (never moves), Dust Bunny
(acts every turn), Pebblin (tough, every other turn). They sleep until the hero
is within 5 steps. `!` marks foes that act next. All damage is fixed, nothing is
rolled during play. **Spikes** swap every turn; ending a turn on spikes that
were showing costs 2.

**Generator:** the grid is split into rooms joined by single gaps, so the rooms
form a tree. Locked doors sit on the one way to the stairs and each key is
placed before its door. `DungeonLevel.shortestRoute` proves the route, and a
draft is kept only if `DashBot` clears it with every starter class without a
potion. This also holds for any story seed.

**Curve:** 1 to 7 foes, 0 to 3 doors, spikes from floor 4, some floors need the
gold key, and floors 10, 20 and 30 want every foe gone. Story keys: `key`, `foes`.

**Stars:** clear 1, +1 for at least half of the hearts left, +1 for turns within
par (shortest route + 6 + 2 per foe, or 5 per foe when all must go).
