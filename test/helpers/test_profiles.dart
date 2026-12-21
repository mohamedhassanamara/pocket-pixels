import 'package:pocket_pixels/adventure/hero/gear.dart';
import 'package:pocket_pixels/adventure/hero/hero_look.dart';
import 'package:pocket_pixels/adventure/hero/hero_models.dart';
import 'package:pocket_pixels/adventure/story/story_data.dart';
import 'package:pocket_pixels/adventure/story/story_state.dart';
import 'package:pocket_pixels/progress/player_profile.dart';

/// A profile with everything open: long names, all gear, the whole story.
PlayerProfile richProfile() => PlayerProfile(
  hero: HeroState(
    chosen: true,
    name: 'WWWWWWWW',
    gold: 99999,
    xp: 99999,
    gear: {for (final g in Gear.all) g.id: g.price > 0 ? Gear.maxUpgrade : 1},
    skins: {for (final s in HeroSkins.all) s.id},
  ),
  story: StoryState(nodes: {for (final p in StoryData.places) p.id: 3}),
);

/// A chosen hero who has finished every story node before [nodeId].
PlayerProfile storyProfile(String nodeId) => PlayerProfile(
  hero: HeroState(chosen: true),
  story: StoryState(nodes: {for (final p in StoryData.places.takeWhile((p) => p.id != nodeId)) p.id: 1}),
);
