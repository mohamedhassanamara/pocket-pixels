# Bubble Pop (Calm)

Pixel bubbles drift up from a sandy floor. Tap the bubbles that match the
target shown top-left. Wrong pops are harmless and bubbles that float away
are simply gone. No timer, no fail state. Built with Flame
(`bubble_pop_flame.dart`); the simulation is pure Dart (`BubbleField`).

**Colour levels:** the target is a colour; 2 to 6 colours in play.
**Pattern levels:** the target is a glyph on the bubble and the colours are random decoration; 2 to 6
glyphs in play. They turn up on every third level from World 2 on and take three of four levels
from tier 15 (difficulty × 29).

**Difficulty mapping:** targets 6 to 20 (at most 24), spawn interval 0.9 s to 0.55 s (at least 0.5),
rise speed 12-18 to 20-30 px/s, target chance 60% to 35% (at least 30%). After two non-targets in a
row the next bubble is always a target, so every level finishes in well under 5 minutes.

**Modifiers:** only gentle ones: dawn, dusk or moonlight over the scene, rain, snow, or quieter music.

**Shape mode:** every colour has a fixed glyph that is drawn on the bubble,
so colour levels are playable without colour.

**Zen (endless):** every bubble counts. The run ends when you tap DONE or
after 5 calm minutes. Reports `popped`.

**Stars:** always 3 for finishing (calm game). Score = 10 per target + 2 per
other pop.

**Variety:** neighbouring levels never share a style (`LevelConfig.vary`): five streams
(`BubbleStream`: anywhere, columns, weave, sides, fountain).
