import 'dart:ui';

/// The Pocket Pixels 16-colour palette.
///
/// Sprite grids reference these colours by hex digit (`0`-`f`).
abstract final class P {
  static const navy = 0; // background
  static const ink = 1; // panels
  static const slate = 2;
  static const grey = 3;
  static const white = 4; // text
  static const red = 5;
  static const orange = 6;
  static const yellow = 7;
  static const green = 8;
  static const forest = 9;
  static const teal = 10; // calm
  static const blue = 11;
  static const lilac = 12; // calm
  static const pink = 13;
  static const sand = 14; // calm
  static const brown = 15;
}

class Palette {
  const Palette(this.name, this.colors);

  final String name;
  final List<Color> colors;

  Color operator [](int index) => colors[index & 15];

  static const standard = Palette('Pocket', [
    Color(0xFF1A1C2C),
    Color(0xFF2B2D45),
    Color(0xFF4A4E6D),
    Color(0xFF8B8FA8),
    Color(0xFFF4EFE2),
    Color(0xFFE04A4A),
    Color(0xFFF08A3C),
    Color(0xFFF6D25A),
    Color(0xFF6CC24A),
    Color(0xFF2F7D4F),
    Color(0xFF4FB8B0),
    Color(0xFF3E7CD8),
    Color(0xFFA98BD8),
    Color(0xFFF08AB4),
    Color(0xFFE3C99A),
    Color(0xFF8A5A3C),
  ]);

  static const highContrast = Palette('High contrast', [
    Color(0xFF000000),
    Color(0xFF151515),
    Color(0xFF5A5A5A),
    Color(0xFFB4B4B4),
    Color(0xFFFFFFFF),
    Color(0xFFFF3030),
    Color(0xFFFF8C00),
    Color(0xFFFFEE00),
    Color(0xFF38FF38),
    Color(0xFF00A651),
    Color(0xFF00E5D8),
    Color(0xFF3399FF),
    Color(0xFFC59BFF),
    Color(0xFFFF66CC),
    Color(0xFFFFD99A),
    Color(0xFFB0703F),
  ]);

  /// Cosmetic themes sold in the shop. They keep hue roles but shift tones.
  static const dusk = Palette('Dusk', [
    Color(0xFF201634),
    Color(0xFF34254F),
    Color(0xFF5B4677),
    Color(0xFF9C8CB4),
    Color(0xFFFBEFE6),
    Color(0xFFE5566B),
    Color(0xFFF2985A),
    Color(0xFFF7D774),
    Color(0xFF7FCB6A),
    Color(0xFF3C8A64),
    Color(0xFF5EC4C0),
    Color(0xFF5A86E0),
    Color(0xFFB79AE4),
    Color(0xFFF39DC1),
    Color(0xFFEBD2A8),
    Color(0xFF946247),
  ]);

  static const moss = Palette('Moss', [
    Color(0xFF14221C),
    Color(0xFF203629),
    Color(0xFF3D5A47),
    Color(0xFF86A08C),
    Color(0xFFF0F2E0),
    Color(0xFFD9573F),
    Color(0xFFE8913F),
    Color(0xFFEDD35C),
    Color(0xFF8BCB53),
    Color(0xFF3F8A4A),
    Color(0xFF5DBBA0),
    Color(0xFF4C88C7),
    Color(0xFFA996D0),
    Color(0xFFE891A8),
    Color(0xFFDCCB98),
    Color(0xFF85603D),
  ]);

  static const Map<String, Palette> all = {'standard': standard, 'dusk': dusk, 'moss': moss};

  /// The palette every painter reads. Swapped by settings / cosmetics.
  static Palette current = standard;
}

/// Shorthand for `Palette.current[i]`.
Color pc(int i) => Palette.current[i];
