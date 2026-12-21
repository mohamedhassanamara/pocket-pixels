import 'package:pocket_pixels/adventure/story/chapters/ember_peaks.dart';
import 'package:pocket_pixels/adventure/story/chapters/frost_hollow.dart';
import 'package:pocket_pixels/adventure/story/chapters/mossy_vale.dart';
import 'package:pocket_pixels/adventure/story/chapters/shadow_keep.dart';
import 'package:pocket_pixels/adventure/story/chapters/sky_ruins.dart';
import 'package:pocket_pixels/adventure/story/chapters/sunken_crypt.dart';
import 'package:pocket_pixels/adventure/story/story_models.dart';

/// The whole story. To add a chapter, write a file in `chapters/`, add it here
/// and add its boss to `BossData.all`.
abstract final class StoryData {
  static const List<StoryChapter> chapters = [mossyVale, sunkenCrypt, emberPeaks, frostHollow, skyRuins, shadowKeep];

  /// Every node in story order.
  static final List<StoryPlace> places = [
    for (final c in chapters)
      for (var i = 0; i < c.nodes.length; i++) StoryPlace(c, i),
  ];

  static StoryPlace? node(String id) {
    for (final p in places) {
      if (p.id == id) return p;
    }
    return null;
  }

  static const credits = [
    ('POCKET PIXELS', 'Story Mode'),
    ('THE HERO', '{hero}'),
    ('MAPS (MOSTLY ACCURATE)', 'Fern'),
    ('TURNIPS', 'Elder Turnip'),
    ('MOSS AND SHOUTING', 'Old Mosswhisker'),
    ('WAISTCOATS', 'Baron Barnacle'),
    ('WARM MILK', 'Magmoo'),
    ('SCARF MODEL', 'Frost Wyrm'),
    ('CHOREOGRAPHY', 'Duchess Gale'),
    ('KEEPER OF THE GREAT LANTERN', 'King Umbra'),
    ('NIGHT LIGHT', 'The Duck'),
    ('AND YOU', 'Thank you for playing!'),
  ];
}
