import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/core/utils/date_utils.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_game.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_rules.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_shop.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_state.dart';
import 'package:pocket_pixels/games/adventure/shared/scene.dart';
import 'package:pocket_pixels/games/adventure/shared/stage_play.dart';
import 'package:pocket_pixels/games/depth/play_modes.dart';
import 'package:pocket_pixels/games/depth/rank_medal.dart';
import 'package:pocket_pixels/games/depth/worlds.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';
import 'package:pocket_pixels/screens/widgets/pixel_scaffold.dart';

/// The road of one world: five stops and the bends between them.
class WorldRoad {
  WorldRoad(String gameId, this.world) {
    final rng = SeededRng(SeededRng.levelSeed('$gameId-map', world));
    final flip = rng.nextInt(2) == 0;
    for (var i = 0; i < kStagesPerWorld; i++) {
      final high = i.isEven == flip;
      stops.add(Offset(20.0 + i * 35, (high ? 34 : 86) + rng.nextInt(18) - 9));
    }
    for (var i = 0; i < 26; i++) {
      final p = Offset(8.0 + rng.nextInt(164), 14.0 + rng.nextInt(100));
      if (stops.every((s) => (s - p).distance > 20) && decor.every((d) => (d.$1 - p).distance > 17) && !_onRoad(p)) {
        decor.add((p, rng.nextInt(99)));
      }
    }
  }

  static const size = Size(180, 124);

  final int world;
  final List<Offset> stops = [];
  final List<(Offset, int)> decor = [];

  bool _onRoad(Offset p) => dots(stops).any((d) => (d - p).distance < 12);

  /// Points along the road, going sideways first and then up or down.
  static List<Offset> dots(List<Offset> stops) => [
    for (var i = 0; i + 1 < stops.length; i++)
      for (final (a, b) in [
        (stops[i], Offset((stops[i].dx + stops[i + 1].dx) / 2, stops[i].dy)),
        (
          Offset((stops[i].dx + stops[i + 1].dx) / 2, stops[i].dy),
          Offset((stops[i].dx + stops[i + 1].dx) / 2, stops[i + 1].dy),
        ),
        (Offset((stops[i].dx + stops[i + 1].dx) / 2, stops[i + 1].dy), stops[i + 1]),
      ])
        for (var t = 0.0; t < 1; t += 5 / math.max(5, (b - a).distance)) Offset.lerp(a, b, t)!,
  ];
}

/// Map of a campaign: one world at a time, with the chosen stage below.
class CampaignMapScreen extends ConsumerStatefulWidget {
  const CampaignMapScreen({required this.game, super.key});

  final CampaignGame game;

  @override
  ConsumerState<CampaignMapScreen> createState() => _CampaignMapScreenState();
}

class _CampaignMapScreenState extends ConsumerState<CampaignMapScreen> {
  CampaignSpec get spec => widget.game.spec;
  late final List<WorldRoad> _roads = [for (var w = 0; w < kWorlds; w++) WorldRoad(widget.game.id, w)];
  int? _picked;
  bool _master = false;

  int _next() {
    final c = ref.read(progressProvider).peekCampaign(widget.game.id);
    for (final s in spec.stages) {
      if (c == null || _goals(c, s.index) & Goal.clear == 0) return s.index;
    }
    return kCampaignStages - 1;
  }

  int _goals(CampaignState? c, int stage) => (_master ? c?.masterGoals[stage] : c?.goals[stage]) ?? 0;

  bool _open(CampaignState? c, StageSpec s) =>
      _master ? CampaignRules.isMasterUnlocked(c, s) : CampaignRules.isUnlocked(c, s);

  void _show(List<Scene> scenes) {
    final still = ref.read(progressProvider).settings.reduceMotion;
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: Duration.zero,
        pageBuilder: (context, _, _) => Scaffold(
          body: SafeArea(
            child: PixelViewport(
              child: ScenePlayer(scenes: scenes, still: still, onDone: () => Navigator.of(context).pop()),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(progressProvider);
    final c = p.peekCampaign(widget.game.id);
    final accent = widget.game.category.accent;
    final picked = _picked ?? _next();
    final stage = spec.stages[picked];
    final world = stage.world;
    final w = spec.worlds[world];
    final open = _open(c, stage);
    final goals = _goals(c, picked);
    final mode = _master ? LevelMode.master : LevelMode.normal;
    final best = p.peekGame(widget.game.id)?.record(mode, picked)?.bestTimeMs;
    bool worldOpen(int i) => i >= 0 && i < kWorlds && _open(c, spec.stages[i * kStagesPerWorld]);
    void go(int i) => setState(() => _picked = i * kStagesPerWorld);

    return PixelScaffold(
      title: widget.game.title.toUpperCase(),
      accent: accent,
      actions: [
        PixelIconButton(
          icon: Sprites.question,
          semanticLabel: 'How to play',
          onPressed: () => showPixelDialog<void>(
            context,
            title: 'HOW TO PLAY',
            body: PixelText(widget.game.howToPlay, height: 2),
            actions: [PixelButton(label: 'OK', onPressed: () => Navigator.of(context).pop())],
          ),
        ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              PixelIconButton(
                icon: Sprites.back,
                semanticLabel: 'Previous world',
                onPressed: worldOpen(world - 1) ? () => go(world - 1) : null,
              ),
              Expanded(
                child: Column(
                  children: [
                    PixelText('${_master ? 'MASTER ' : ''}WORLD ${world + 1}', size: 7, color: pc(P.grey)),
                    const SizedBox(height: 4),
                    PixelText(w.name.toUpperCase(), size: 10, color: accent, align: TextAlign.center, maxLines: 2),
                  ],
                ),
              ),
              Transform.flip(
                flipX: true,
                child: PixelIconButton(
                  icon: Sprites.back,
                  semanticLabel: 'Next world',
                  onPressed: worldOpen(world + 1) ? () => go(world + 1) : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          AspectRatio(
            aspectRatio: WorldRoad.size.aspectRatio,
            child: LayoutBuilder(
              builder: (context, box) {
                final k = box.maxWidth / WorldRoad.size.width;
                return Stack(
                  children: [
                    CustomPaint(
                      size: box.biggest,
                      painter: _MapPainter(spec, _roads[world], picked, [
                        for (var i = 0; i < kStagesPerWorld; i++)
                          if (_open(c, spec.stages[world * kStagesPerWorld + i]))
                            _goals(c, world * kStagesPerWorld + i)
                          else
                            -1,
                      ]),
                    ),
                    for (final (i, o) in _roads[world].stops.indexed)
                      Positioned(
                        left: o.dx * k - 24,
                        top: o.dy * k - 24,
                        width: 48,
                        height: 48,
                        child: Semantics(
                          button: true,
                          label: 'Stage ${world + 1}-${i + 1}',
                          child: GestureDetector(
                            key: ValueKey('stage-${world * kStagesPerWorld + i}'),
                            behavior: HitTestBehavior.opaque,
                            onTap: () => setState(() => _picked = world * kStagesPerWorld + i),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          PixelPanel(
            border: accent,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PixelText('${stage.label} ${stage.name.toUpperCase()}', size: 9, color: pc(P.yellow)),
                const SizedBox(height: 10),
                if (stage.isBoss) ...[
                  Row(
                    children: [
                      SpriteView(w.boss.sprite, cell: w.boss.sprite.length > 24 ? 1 : 2),
                      const SizedBox(width: 10),
                      Expanded(child: PixelText('Boss: ${w.boss.name}')),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
                _GoalLine('Clear the stage', done: goals & Goal.clear != 0),
                _GoalLine(
                  stage.secrets == 0 ? 'Every secret (none here)' : 'Find ${stage.secrets} ${spec.secretName}',
                  done: goals & Goal.secrets != 0,
                ),
                _GoalLine(
                  'No hit, or ${formatDuration(Duration(seconds: stage.targetSeconds))}',
                  done: goals & Goal.swift != 0,
                ),
                if (best != null) ...[
                  const SizedBox(height: 4),
                  PixelText('Best time ${formatDuration(Duration(milliseconds: best))}', size: 7, color: pc(P.grey)),
                ],
                const SizedBox(height: 12),
                PixelButton(
                  label: open ? 'PLAY' : 'LOCKED',
                  color: accent,
                  expand: true,
                  onPressed: open ? () => context.push(playPath(widget.game.id, picked, mode: mode)) : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (CampaignRules.isCleared(c, picked))
            _TrialPanel(
              times: spec.trial(picked),
              board: c?.boards[picked] ?? const [],
              onRace: () => context.push(playPath(widget.game.id, picked, mode: LevelMode.trial)),
            ),
          const SectionTitle('MORE TO DO'),
          PixelButton(
            label: _master ? 'BACK TO THE CAMPAIGN' : 'MASTER QUEST',
            icon: c?.endingSeen ?? false ? Sprites.flame : Sprites.lock,
            color: pc(_master ? P.slate : P.red),
            expand: true,
            onPressed: !(c?.endingSeen ?? false)
                ? null
                : () => setState(() {
                    _master = !_master;
                    _picked = null;
                  }),
          ),
          const SizedBox(height: 4),
          PixelText(
            c?.endingSeen ?? false
                ? 'Everything the other way round, and harder. Stars: '
                      '${c!.masterGoals.values.fold(0, (a, g) => a + Goal.count(g))}/${kCampaignStages * 3}'
                : 'Opens with the ending.',
            size: 6,
            color: pc(P.grey),
          ),
          const SizedBox(height: 10),
          PixelButton(
            label: 'CHALLENGE ROOMS',
            icon: Sprites.trophy,
            color: pc(P.forest),
            expand: true,
            onPressed: () => context.push('/rooms/${widget.game.id}'),
          ),
          const SectionTitle('AFTER THE ENDING'),
          for (final s in spec.postStages)
            _PostRow(
              stage: s,
              open: CampaignRules.isUnlocked(c, s),
              record: c?.records[s.mode!.recordKey(s.variant)],
              onTap: () => context.push('/play/${widget.game.id}/${s.index}'),
            ),
          if (widget.game.shop case final shop?) ...[
            SectionTitle(shop.title),
            ShopPanel(gameId: widget.game.id, shop: shop),
          ],
          const SectionTitle('STORY'),
          Row(
            children: [
              Expanded(
                child: PixelButton(
                  label: 'BEGINNING',
                  color: pc(P.slate),
                  expand: true,
                  onPressed: () => _show(spec.intro),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: PixelButton(
                  label: 'ENDING',
                  color: pc(P.slate),
                  expand: true,
                  onPressed: c?.endingSeen ?? false ? () => _show(spec.ending) : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Medal times of a stage and the best runs on this device.
class _TrialPanel extends StatelessWidget {
  const _TrialPanel({required this.times, required this.board, required this.onRace});

  final TrialTimes times;
  final List<int> board;
  final VoidCallback onRace;

  @override
  Widget build(BuildContext context) => PixelPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PixelText('TIME TRIAL', color: pc(P.yellow)),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final (rank, time) in [
                    (Mastery.gold, times.gold),
                    (Mastery.silver, times.silver),
                    (Mastery.bronze, times.bronze),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Row(
                        children: [
                          RankMedal(rank, cell: 1.5),
                          const SizedBox(width: 6),
                          Flexible(child: PixelText(formatExact((time * 1000).round()), size: 7, maxLines: 1)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (board.isEmpty) PixelText('No run yet', size: 7, color: pc(P.grey)),
                  for (final (i, ms) in board.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: PixelText(
                        '${i + 1}. ${formatExact(ms)}',
                        size: 7,
                        maxLines: 1,
                        color: pc(switch (times.medal(ms / 1000)) {
                          3 => P.yellow,
                          2 => P.white,
                          1 => P.orange,
                          _ => P.grey,
                        }),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        PixelButton(label: 'RACE THE CLOCK', color: pc(P.blue), expand: true, onPressed: onRace),
      ],
    ),
  );
}

class _GoalLine extends StatelessWidget {
  const _GoalLine(this.text, {required this.done});

  final String text;
  final bool done;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        SpriteView(done ? Sprites.star : Sprites.starEmpty, cell: 1.5),
        const SizedBox(width: 8),
        Expanded(child: PixelText(text, size: 7, color: done ? null : pc(P.grey))),
      ],
    ),
  );
}

class _PostRow extends StatelessWidget {
  const _PostRow({required this.stage, required this.open, required this.record, required this.onTap});

  final StageSpec stage;
  final bool open;
  final num? record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final mode = stage.mode!;
    final best = record == null
        ? '-'
        : switch (mode.record) {
            RecordKind.time => formatExact(record!.toInt()),
            RecordKind.score => '$record',
            RecordKind.stars => '$record/3',
          };
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: PixelButton(
        color: pc(P.ink),
        semanticLabel: '${stage.name}, ${open ? 'best $best' : 'locked'}',
        onPressed: open ? onTap : null,
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PixelText(stage.name.toUpperCase(), size: 8, color: open ? pc(P.yellow) : pc(P.grey)),
                  const SizedBox(height: 4),
                  PixelText(mode.text, size: 6, color: pc(P.grey)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (open) PixelText(best) else const SpriteView(Sprites.lock, cell: 2),
          ],
        ),
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  _MapPainter(this.spec, this.road, this.picked, this.state);

  final CampaignSpec spec;
  final WorldRoad road;
  final int picked;

  /// Star bits per stop, or -1 while locked.
  final List<int> state;

  static const Sprite _boss = ['4.4.4.4', '4444444', '4414144', '4444444', '4411144', '4444444'];

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.width / WorldRoad.size.width;
    final look = spec.worlds[road.world].look;
    final p = pixelPaint(pc(look.ground));
    final atlas = SpriteAtlas.instance;
    canvas
      ..save()
      ..clipRect(Offset.zero & size, doAntiAlias: false)
      ..scale(k)
      ..drawRect(Offset.zero & WorldRoad.size, p);
    p.color = Color.lerp(pc(look.ground), pc(look.patch), 0.4)!;
    for (final (o, n) in road.decor) {
      canvas
        ..drawRect(Rect.fromCenter(center: o + const Offset(2, 6), width: 22.0 + n % 7, height: 6), p)
        ..drawRect(Rect.fromCenter(center: o + const Offset(2, 6), width: 14.0 + n % 7, height: 10), p);
    }
    for (final (i, d) in WorldRoad.dots(road.stops).indexed) {
      p.color = pc(look.path);
      canvas.drawRect(Rect.fromCenter(center: _r(d), width: i.isEven ? 6 : 4, height: i.isEven ? 4 : 6), p);
    }
    for (final (o, n) in road.decor) {
      final s = look.decor[n % look.decor.length];
      atlas.draw(canvas, s, (o.dx - s.spriteWidth / 2).roundToDouble(), (o.dy + 8 - s.spriteHeight).roundToDouble());
    }
    for (final (i, o) in road.stops.indexed) {
      final goals = state[i];
      final c = _r(o);
      final boss = i == kStagesPerWorld - 1;
      final r = boss ? 9.0 : 7.0;
      p.color = pc(P.navy);
      canvas
        ..drawRect(Rect.fromCenter(center: c, width: r * 2 + 2, height: r * 2 - 2), p)
        ..drawRect(Rect.fromCenter(center: c, width: r * 2 - 2, height: r * 2 + 2), p);
      p.color = pc(goals < 0 ? P.slate : (goals & Goal.clear != 0 ? P.yellow : P.red));
      canvas
        ..drawRect(Rect.fromCenter(center: c, width: r * 2, height: r * 2 - 4), p)
        ..drawRect(Rect.fromCenter(center: c, width: r * 2 - 4, height: r * 2), p);
      if (boss) atlas.draw(canvas, _boss, c.dx - 3, c.dy - 3);
      for (var s = 0; s < 3; s++) {
        p.color = pc(goals > 0 && s < Goal.count(goals) ? P.white : P.navy);
        if (goals >= 0) canvas.drawRect(Rect.fromLTWH(c.dx - 7 + s * 5, c.dy + r + 2, 4, 3), p);
      }
    }
    final at = _r(road.stops[picked % kStagesPerWorld]);
    final h = spec.hero;
    atlas.draw(canvas, h, at.dx - (h.spriteWidth / 2).floor(), at.dy - h.spriteHeight + 2);
    p.color = pc(P.navy);
    strokeRectPx(canvas, Offset.zero & WorldRoad.size, p);
    canvas.restore();
  }

  static Offset _r(Offset o) => Offset(o.dx.roundToDouble(), o.dy.roundToDouble());

  @override
  bool shouldRepaint(_MapPainter old) => true;
}
