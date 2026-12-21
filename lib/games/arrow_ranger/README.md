# Arrow Ranger (Adventure)

Top-down gate defence. Drag to aim, hold for a full draw, let go to shoot.
Dragging below the wall aims like a slingshot. After each wave, pick one of
three upgrades.

- `arrow_ranger_level.dart` makes the waves from the seed; `arrow_ranger_logic.dart`
  is the whole simulation (pure Dart, pooled foes and arrows).
- 3 to 5 waves of 8 to 15 foes. Foe HP, spawn rate and the mix of kinds rise
  with difficulty; every fifth level ends with an ogre.
- Foes: slime, bat (zigzags), boar (fast), turtle (tough), jelly (splits in
  two), ogre. Each costs the gate 1 to 4 points when it gets there.
- Upgrades: damage, draw speed, extra arrow, piercing, slowing, splash, and
  mending the gate by 4.
- Hero: attack adds damage (half above 8), speed shortens the draw, HP and
  defence add up to 6 gate points on top of the base 10.
- Stars: 3 with at least 80% of the gate left, 2 with at least 40%, otherwise 1.
- Story keys: `waves` (1-8) and `gate` (exact gate points, no hero bonus).
