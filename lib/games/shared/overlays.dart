import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/game_contract.dart';

/// A centred panel over a dimmed backdrop.
class ShellOverlay extends StatelessWidget {
  const ShellOverlay({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: pc(P.navy).withValues(alpha: 0.88),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: PixelPanel(shadow: true, border: pc(P.white), padding: const EdgeInsets.all(16), child: child),
          ),
        ),
      ),
    );
  }
}

class TutorialOverlay extends StatelessWidget {
  const TutorialOverlay({required this.game, required this.onDone, super.key, this.buttonLabel = 'GOT IT'});

  final MiniGame game;
  final VoidCallback onDone;
  final String buttonLabel;

  @override
  Widget build(BuildContext context) {
    return ShellOverlay(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: SpriteView(game.iconSprite, cell: 4)),
          const SizedBox(height: 12),
          PixelText(game.title.toUpperCase(), size: 12, color: game.category.accent, align: TextAlign.center),
          const SizedBox(height: 4),
          PixelText('HOW TO PLAY', size: 8, color: pc(P.grey), align: TextAlign.center),
          const SizedBox(height: 16),
          PixelText(game.howToPlay, height: 2),
          const SizedBox(height: 20),
          PixelButton(
            label: buttonLabel,
            onPressed: onDone,
            color: game.category.accent,
            sfx: Sfx.select,
            expand: true,
          ),
        ],
      ),
    );
  }
}

class NoteOverlay extends StatelessWidget {
  const NoteOverlay({required this.title, required this.text, required this.onDone, super.key});

  final String title;
  final String text;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return ShellOverlay(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PixelText(title, size: 12, color: pc(P.yellow), align: TextAlign.center),
          const SizedBox(height: 16),
          PixelText(text, height: 2),
          const SizedBox(height: 20),
          PixelButton(label: 'START', onPressed: onDone, color: pc(P.green), sfx: Sfx.select, expand: true),
        ],
      ),
    );
  }
}

class PauseOverlay extends StatelessWidget {
  const PauseOverlay({
    required this.onResume,
    required this.onHowTo,
    required this.onQuit,
    this.onRestart,
    this.onSkip,
    super.key,
  });

  final VoidCallback onResume;

  /// Null inside a run, where a round is played once.
  final VoidCallback? onRestart;

  /// Goes on to another game. Only in Your Mix.
  final VoidCallback? onSkip;
  final VoidCallback onHowTo;
  final VoidCallback onQuit;

  @override
  Widget build(BuildContext context) {
    return ShellOverlay(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PixelText('PAUSED', size: 16, color: pc(P.yellow), align: TextAlign.center),
          const SizedBox(height: 20),
          PixelButton(label: 'RESUME', icon: Sprites.play, onPressed: onResume, color: pc(P.green), expand: true),
          const SizedBox(height: 8),
          if (onRestart != null) ...[
            PixelButton(label: 'RESTART', icon: Sprites.restart, onPressed: onRestart, expand: true),
            const SizedBox(height: 8),
          ],
          if (onSkip != null) ...[
            PixelButton(label: 'SKIP GAME', color: pc(P.pink), onPressed: onSkip, expand: true),
            const SizedBox(height: 8),
          ],
          PixelButton(
            label: 'HOW TO PLAY',
            icon: Sprites.question,
            onPressed: onHowTo,
            color: pc(P.slate),
            expand: true,
          ),
          const SizedBox(height: 8),
          PixelButton(label: 'QUIT', icon: Sprites.home, onPressed: onQuit, color: pc(P.red), expand: true),
        ],
      ),
    );
  }
}

/// Five pixel faces. Optional, never framed as anything clinical.
class MoodPicker extends StatelessWidget {
  const MoodPicker({required this.onPick, super.key, this.selected});

  final ValueChanged<int> onPick;
  final int? selected;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        for (var i = 1; i <= 5; i++)
          Semantics(
            button: true,
            label: 'Mood $i of 5',
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => onPick(i),
              child: Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border.all(color: selected == i ? pc(P.white) : Colors.transparent, width: kPx),
                ),
                child: SpriteView(Sprites.moods[i - 1], cell: 4),
              ),
            ),
          ),
      ],
    );
  }
}

class MoodOverlay extends StatelessWidget {
  const MoodOverlay({required this.onPick, required this.onSkip, super.key});

  final ValueChanged<int> onPick;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    return ShellOverlay(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PixelText('HOW DO YOU FEEL?', size: 10, color: pc(P.teal), align: TextAlign.center),
          const SizedBox(height: 8),
          PixelText('Just a note for you. Skip anytime.', color: pc(P.grey), align: TextAlign.center),
          const SizedBox(height: 16),
          MoodPicker(onPick: onPick),
          const SizedBox(height: 16),
          PixelButton(label: 'SKIP', onPressed: onSkip, color: pc(P.slate), expand: true),
        ],
      ),
    );
  }
}

/// A quiet note about casino play time. It never pauses or blocks the game.
class SessionReminder extends StatelessWidget {
  const SessionReminder({required this.minutes, required this.onClose, super.key});

  final int minutes;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(8),
    child: PixelPanel(
      border: pc(P.teal),
      padding: const EdgeInsets.all(8),
      child: Row(
        children: [
          Expanded(
            child: PixelText("You've played Casino for $minutes minutes. A stretch feels nice, too.", height: 1.7),
          ),
          const SizedBox(width: 8),
          PixelButton(label: 'OK', onPressed: onClose, color: pc(P.slate)),
        ],
      ),
    ),
  );
}
