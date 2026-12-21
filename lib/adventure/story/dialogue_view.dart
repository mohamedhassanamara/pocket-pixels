import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/adventure/hero/hero_look.dart';
import 'package:pocket_pixels/adventure/story/map_scenery.dart';
import 'package:pocket_pixels/adventure/story/portraits.dart';
import 'package:pocket_pixels/adventure/story/story_models.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';

/// Shows [lines] one at a time with a typewriter effect. A tap completes the
/// line, the next tap moves on.
class DialogueView extends StatefulWidget {
  const DialogueView({
    required this.chapter,
    required this.lines,
    required this.look,
    required this.heroName,
    required this.onDone,
    super.key,
    this.instant = false,
    this.onLine,
  });

  final StoryChapter chapter;
  final List<Line> lines;
  final HeroLook look;
  final String heroName;
  final VoidCallback onDone;

  /// Skips the typewriter (reduce motion).
  final bool instant;
  final VoidCallback? onLine;

  static const charsPerSecond = 45;

  @override
  State<DialogueView> createState() => _DialogueViewState();
}

class _DialogueViewState extends State<DialogueView> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  int _index = 0;
  int _shown = 0;
  bool _finished = false;

  String get _text => widget.lines[_index].text.replaceAll('{hero}', widget.heroName);

  @override
  void initState() {
    super.initState();
    _startLine();
  }

  void _startLine() {
    _ticker.stop();
    _shown = widget.instant ? _text.length : 0;
    if (!widget.instant) _ticker.start();
  }

  void _onTick(Duration t) {
    final n = (t.inMilliseconds * DialogueView.charsPerSecond ~/ 1000).clamp(0, _text.length);
    if (n == _shown) return;
    setState(() => _shown = n);
    if (n == _text.length) _ticker.stop();
  }

  void _tap() {
    if (_finished) return;
    if (_shown < _text.length) {
      _ticker.stop();
      setState(() => _shown = _text.length);
      return;
    }
    if (_index + 1 >= widget.lines.length) {
      _end();
      return;
    }
    widget.onLine?.call();
    setState(() {
      _index++;
      _startLine();
    });
  }

  void _end() {
    if (_finished) return;
    _finished = true;
    _ticker.stop();
    widget.onDone();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  /// Whoever last talked with the hero stays on stage.
  Speaker? get _partner {
    for (var i = _index; i >= 0; i--) {
      final s = widget.lines[i].speaker;
      if (s != Speaker.hero && s != Speaker.narrator) return s;
    }
    return null;
  }

  Widget _actor(Sprite sprite, {required bool speaking}) => Expanded(
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.bottomCenter,
      child: SpriteView(sprite, cell: 128 / sprite.length, opacity: speaking ? 1 : 0.45),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final line = widget.lines[_index];
    final name = Portraits.nameOf(line.speaker, widget.chapter, widget.heroName);
    return Scaffold(
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _tap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: SceneryPainter(widget.chapter)),
            SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Column(
                    children: [
                      Align(
                        alignment: Alignment.centerRight,
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: PixelButton(label: 'SKIP', color: pc(P.slate), onPressed: _end),
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              _actor(widget.look.idle, speaking: line.speaker == Speaker.hero),
                              const SizedBox(width: 16),
                              if (_partner case final other?)
                                _actor(
                                  Portraits.of(other, widget.chapter, widget.look)!,
                                  speaking: line.speaker == other,
                                )
                              else
                                const Spacer(),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: Semantics(
                          liveRegion: true,
                          button: true,
                          label: '${name.isEmpty ? '' : '$name: '}$_text',
                          excludeSemantics: true,
                          child: PixelPanel(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (name.isNotEmpty) ...[
                                  PixelText(name.toUpperCase(), size: 10, color: pc(P.yellow)),
                                  const SizedBox(height: 8),
                                ],
                                // The full text reserves its height so the box never jumps.
                                Stack(
                                  children: [
                                    Opacity(opacity: 0, child: PixelText(_text, size: 10, height: 1.8)),
                                    PixelText(_text.substring(0, _shown), size: 10, height: 1.8),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                PixelText(
                                  _shown < _text.length ? ' ' : 'TAP',
                                  size: 7,
                                  color: pc(P.grey),
                                  align: TextAlign.right,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
