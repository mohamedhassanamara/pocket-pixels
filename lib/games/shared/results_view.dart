import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/audio/audio_service.dart';
import 'package:pocket_pixels/core/audio/sfx.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/utils/date_utils.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';
import 'package:pocket_pixels/games/depth/play_modes.dart';
import 'package:pocket_pixels/games/depth/rank_medal.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/games/shared/overlays.dart';
import 'package:pocket_pixels/meta/missions.dart';
import 'package:pocket_pixels/progress/apply_result.dart';
import 'package:pocket_pixels/progress/xp.dart';

class ResultsView extends StatefulWidget {
  const ResultsView({
    required this.game,
    required this.config,
    required this.result,
    required this.reward,
    required this.audio,
    required this.reduceMotion,
    required this.onMenu,
    super.key,
    this.onRetry,
    this.run,
    this.onNext,
    this.nextLabel = 'NEXT',
    this.askMood = false,
    this.onMood,
  });

  final MiniGame game;
  final LevelConfig config;
  final LevelResult result;
  final Reward reward;
  final AudioService audio;
  final bool reduceMotion;

  /// Null inside a run, where a round is played once.
  final VoidCallback? onRetry;
  final RunHost? run;
  final VoidCallback onMenu;
  final VoidCallback? onNext;
  final String nextLabel;
  final bool askMood;
  final ValueChanged<int>? onMood;

  @override
  State<ResultsView> createState() => _ResultsViewState();
}

class _ResultsViewState extends State<ResultsView> {
  int _shown = 0;
  int? _mood;
  final List<Timer> _timers = [];

  @override
  void initState() {
    super.initState();
    final stars = widget.result.cleared ? widget.result.stars : 0;
    if (widget.reduceMotion) {
      _shown = stars;
    } else {
      for (var i = 0; i < stars; i++) {
        _timers.add(
          Timer(Duration(milliseconds: 350 + i * 380), () {
            if (!mounted) return;
            setState(() => _shown = i + 1);
            widget.audio.play(Sfx.star);
          }),
        );
      }
    }
    if (widget.reward.leveledUp) {
      _timers.add(Timer(Duration(milliseconds: 500 + stars * 380), () => widget.audio.play(Sfx.levelUp)));
    }
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.result;
    final rw = widget.reward;
    final accent = widget.game.category.accent;
    final endless = widget.config.isEndless;
    final casino = widget.game.category == GameCategory.casino;
    final title = casino
        ? (r.cleared ? 'TABLE COMPLETE!' : 'NOT THIS TIME')
        : endless
        ? 'RUN OVER'
        : r.cleared && widget.run != null
        ? 'ROUND CLEAR!'
        : r.cleared
        ? 'LEVEL CLEAR!'
        : widget.config.mode == LevelMode.trial && r.completed
        ? 'NO MEDAL YET'
        : widget.run != null
        ? 'ROUND LOST'
        : 'TRY AGAIN';
    return ShellOverlay(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PixelText(title, size: 14, color: r.cleared || endless ? pc(P.yellow) : pc(P.red), align: TextAlign.center),
          const SizedBox(height: 16),
          if (!endless) Center(child: StarRow(earned: _shown, cell: 5)),
          if (!endless) const SizedBox(height: 16),
          if (widget.run case final run?) ...run.summary(context),
          if (r.stats['goals'] case final num goals when r.cleared) ...[
            _goal('CLEARED', goals.toInt() & 1 != 0),
            _goal('ALL SECRETS', goals.toInt() & 2 != 0),
            _goal(
              'NO HIT OR ${formatDuration(Duration(seconds: (r.stats['swiftSeconds'] ?? 0).toInt()))}',
              goals.toInt() & 4 != 0,
            ),
            const SizedBox(height: 8),
          ],
          if (casino) ...[
            _row('ROUNDS', '${r.stats['rounds'] ?? 0}'),
            _row('CHIPS', '${(r.stats['net'] ?? 0) > 0 ? '+' : ''}${r.stats['net'] ?? 0}'),
          ] else ...[
            if (widget.config.mode != LevelMode.trial) _row('SCORE', '${r.score}'),
            if (widget.run == null && widget.config.mode != LevelMode.trial)
              _row('BEST', '${rw.newBest ? r.score : rw.previousBest}${rw.newBest ? ' NEW!' : ''}'),
          ],
          if (r.stats['ruleBroken'] != null) ...[
            PixelText('The rule was broken.', color: pc(P.orange), align: TextAlign.center),
            const SizedBox(height: 6),
          ],
          if (r.stats['trialMs'] case final num ms) ...[
            _row('TIME', formatExact(ms.toInt())),
            _row('BEST', formatExact((r.stats['bestMs'] ?? ms).toInt())),
            if (r.stats['place'] case final num place when place > 0)
              _row('PLACE', place == 1 ? '1 NEW BEST!' : '$place', color: pc(P.green)),
          ] else
            _row('TIME', formatDuration(r.time)),
          if (rw.xp > 0) _row('XP', '+${rw.xp}', color: pc(P.green)),
          if (rw.coins > 0) _row('COINS', '+${rw.coins}', color: pc(P.yellow)),
          for (final name in rw.unlocks) ...[
            const SizedBox(height: 8),
            PixelText('FOUND: ${name.toUpperCase()}', color: pc(P.lilac), align: TextAlign.center),
          ],
          if (rw.rank case final rank?) ...[
            const SizedBox(height: 8),
            Center(child: RankMedal(rank, cell: 3)),
            const SizedBox(height: 4),
            PixelText('${rank.label} RANK!', color: pc(rank.color), align: TextAlign.center),
          ],
          if (rw.leveledUp) ...[
            const SizedBox(height: 8),
            PixelText(
              'LEVEL UP! LV ${rw.newLevel} ${Xp.titleFor(rw.newLevel).toUpperCase()}',
              color: pc(P.yellow),
              align: TextAlign.center,
            ),
          ],
          if (rw.freezeUsed) ...[
            const SizedBox(height: 8),
            PixelText('Streak freeze used - streak saved!', color: pc(P.teal), align: TextAlign.center),
          ],
          for (final m in rw.missions) ...[
            const SizedBox(height: 8),
            PixelText(
              'MISSION DONE: ${Missions.template(m.templateId)?.describe(m.target) ?? ''}',
              color: pc(P.green),
              align: TextAlign.center,
            ),
          ],
          for (final a in rw.achievements) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SpriteView(Sprites.trophy, cell: 2),
                const SizedBox(width: 8),
                Flexible(child: PixelText(a.title.toUpperCase(), color: pc(P.yellow))),
              ],
            ),
          ],
          if (widget.askMood) ...[
            const SizedBox(height: 16),
            PixelText('HOW DO YOU FEEL NOW?', color: pc(P.teal), align: TextAlign.center),
            const SizedBox(height: 8),
            MoodPicker(
              selected: _mood,
              onPick: (m) {
                if (_mood != null) return;
                setState(() => _mood = m);
                widget.onMood?.call(m);
              },
            ),
          ],
          const SizedBox(height: 20),
          if (widget.onNext != null) ...[
            PixelButton(
              label: widget.nextLabel,
              onPressed: widget.onNext,
              color: accent,
              sfx: Sfx.select,
              expand: true,
            ),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              if (widget.onRetry != null) ...[
                Expanded(
                  child: PixelButton(label: 'RETRY', icon: Sprites.restart, onPressed: widget.onRetry, expand: true),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: PixelButton(
                  label: 'MENU',
                  icon: Sprites.home,
                  onPressed: widget.onMenu,
                  color: pc(P.slate),
                  expand: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// A star condition of an Adventure stage, earned in this or an earlier run.
  Widget _goal(String text, bool done) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        SpriteView(done ? Sprites.star : Sprites.starEmpty, cell: 1.5),
        const SizedBox(width: 8),
        Expanded(child: PixelText(text, color: done ? null : pc(P.grey))),
      ],
    ),
  );

  Widget _row(String k, String v, {Color? color}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        PixelText(k, color: pc(P.grey)),
        const Spacer(),
        PixelText(v, color: color),
      ],
    ),
  );
}
