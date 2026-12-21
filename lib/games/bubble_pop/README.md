# Bubble Pop (Calm)

Pixel bubbles drift up from a sandy floor. Tap the bubbles that match the
target shown top-left. Wrong pops are harmless and bubbles that float away
are simply gone. No timer, no fail state. Built with Flame
(`bubble_pop_flame.dart`); the simulation is pure Dart (`BubbleField`).

**Levels 1-15 (colour):** target is a colour; 2 → 5 colours in play.
**Levels 16-30 (pattern):** target is a glyph on the bubble; colours are
random decoration; 2 → 5 glyphs in play.

**Difficulty curve:** targets 6 → 20, spawn interval 0.9 s → 0.55 s, rise
speed 12-18 → 20-30 px/s, target chance 60% → 35%. After two non-targets in a
row the next bubble is always a target, so every level finishes in well
under 5 minutes.

**Shape mode:** every colour has a fixed glyph that is drawn on the bubble,
so colour levels are playable without colour.

**Zen (endless):** every bubble counts. The run ends when you tap DONE or
after 5 calm minutes. Reports `popped`.

**Stars:** always 3 for finishing (calm game). Score = 10 per target + 2 per
other pop.
