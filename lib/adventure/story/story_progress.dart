import 'package:pocket_pixels/adventure/story/story_data.dart';
import 'package:pocket_pixels/adventure/story/story_models.dart';
import 'package:pocket_pixels/adventure/story/story_state.dart';

/// Pure unlock rules: nodes open one after another, in story order.
abstract final class StoryProgress {
  /// The first unfinished node, or null when the story is complete.
  static StoryPlace? current(StoryState s) {
    for (final p in StoryData.places) {
      if (!s.isDone(p.id)) return p;
    }
    return null;
  }

  static bool isUnlocked(StoryState s, String nodeId) => s.isDone(nodeId) || current(s)?.id == nodeId;

  static bool chapterDone(StoryState s, StoryChapter c) => s.isDone('c${c.number}-boss');

  static bool chapterOpen(StoryState s, StoryChapter c) => isUnlocked(s, c.nodeId(0));

  static int chaptersDone(StoryState s) => StoryData.chapters.where((c) => chapterDone(s, c)).length;

  static StoryPlace? after(String nodeId) {
    final i = StoryData.places.indexWhere((p) => p.id == nodeId);
    return i < 0 || i + 1 >= StoryData.places.length ? null : StoryData.places[i + 1];
  }
}
