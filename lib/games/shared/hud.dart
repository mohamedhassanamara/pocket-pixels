import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/utils/date_utils.dart';

/// Top bar: pause, level label, progress bar and (optionally) a timer.
class GameHud extends StatefulWidget {
  const GameHud({
    required this.label,
    required this.onPause,
    required this.progress,
    required this.clock,
    required this.showTimer,
    required this.frameColor,
    required this.accent,
    super.key,
  });

  final String label;
  final VoidCallback onPause;
  final ValueListenable<double> progress;
  final Stopwatch clock;
  final bool showTimer;
  final Color frameColor;
  final Color accent;

  @override
  State<GameHud> createState() => _GameHudState();
}

class _GameHudState extends State<GameHud> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.showTimer) {
      _timer = Timer.periodic(const Duration(milliseconds: 250), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // The in-game HUD clamps text scale so the bar never overflows.
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
        decoration: BoxDecoration(
          color: pc(P.ink),
          border: Border(
            bottom: BorderSide(color: widget.frameColor, width: kPx),
          ),
        ),
        child: Row(
          children: [
            PixelIconButton(icon: Sprites.pause, onPressed: widget.onPause, semanticLabel: 'Pause'),
            const SizedBox(width: 8),
            PixelText(widget.label, size: 10, color: widget.accent),
            const SizedBox(width: 12),
            Expanded(
              child: ValueListenableBuilder<double>(
                valueListenable: widget.progress,
                builder: (context, v, _) => PixelBar(value: v, color: widget.accent),
              ),
            ),
            if (widget.showTimer) ...[
              const SizedBox(width: 12),
              PixelText(formatDuration(widget.clock.elapsed), size: 10),
            ],
          ],
        ),
      ),
    );
  }
}
