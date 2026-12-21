/// Saved Story Mode progress: stars per finished node.
class StoryState {
  StoryState({Map<String, int>? nodes, this.creditsSeen = false}) : nodes = nodes ?? {};

  factory StoryState.fromJson(Map<String, dynamic> j) => StoryState(
    nodes: (j['nodes'] as Map<String, dynamic>? ?? {}).map((k, v) => MapEntry(k, (v as num).toInt())),
    creditsSeen: j['credits'] as bool? ?? false,
  );

  /// Node id -> best stars (dialogue scenes count as 3).
  final Map<String, int> nodes;
  bool creditsSeen;

  bool isDone(String nodeId) => (nodes[nodeId] ?? 0) > 0;

  Map<String, dynamic> toJson() => {'nodes': nodes, 'credits': creditsSeen};
}
