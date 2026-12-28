import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/core/rng/seeded_rng.dart';
import 'package:pocket_pixels/core/utils/date_utils.dart';
import 'package:pocket_pixels/games/adventure/shared/sprite_tools.dart';
import 'package:pocket_pixels/games/depth/level_intro.dart';
import 'package:pocket_pixels/games/depth/map_sprites.dart';
import 'package:pocket_pixels/games/depth/modifier_sprites.dart';
import 'package:pocket_pixels/games/depth/play_modes.dart';
import 'package:pocket_pixels/games/depth/rank_medal.dart';
import 'package:pocket_pixels/games/depth/worlds.dart';
import 'package:pocket_pixels/games/game_contract.dart';
import 'package:pocket_pixels/meta/runs.dart';
import 'package:pocket_pixels/progress/models.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';
import 'package:pocket_pixels/screens/widgets/pixel_scaffold.dart';

/// Level select of a game with Worlds: a picker on top, and below it the path
/// of one World with its twenty levels.
class WorldMapScreen extends ConsumerStatefulWidget {
  const WorldMapScreen({required this.game, super.key});

  final MiniGame game;

  @override
  ConsumerState<WorldMapScreen> createState() => _WorldMapScreenState();
}

class _WorldMapScreenState extends ConsumerState<WorldMapScreen> {
  final _scroll = ScrollController();
  final _picker = ScrollController();
  bool _hard = false;

  /// 0..9, or [kLevelWorlds] for the hand-made World.
  late int _world;

  MiniGame get game => widget.game;
  LevelMode get _mode => _hard ? LevelMode.hard : LevelMode.normal;
  GameProgress get _progress => ref.read(progressProvider).peekGame(game.id) ?? GameProgress();

  @override
  void initState() {
    super.initState();
    _world = WorldRules.nextLevel(_progress) ~/ kWorldLevels;
    WidgetsBinding.instance.addPostFrameCallback((_) => _showCurrent());
  }

  @override
  void dispose() {
    _scroll.dispose();
    _picker.dispose();
    super.dispose();
  }

  void _showCurrent() {
    if (!mounted) return;
    if (_picker.hasClients) {
      _picker.jumpTo((_world * _WorldChip.width - 100).clamp(0, _picker.position.maxScrollExtent));
    }
    if (!_scroll.hasClients || _world == kLevelWorlds) return;
    final next = WorldRules.nextLevel(_progress, mode: _mode);
    final place = next ~/ kWorldLevels == _world ? next % kWorldLevels : 0;
    _scroll.jumpTo((place * _WorldPath.step - 120).clamp(0, _scroll.position.maxScrollExtent));
  }

  void _pick(int world) {
    setState(() => _world = world);
    WidgetsBinding.instance.addPostFrameCallback((_) => _showCurrent());
  }

  void _toggleHard() {
    _hard = !_hard;
    _pick(WorldRules.nextLevel(_progress, mode: _mode) ~/ kWorldLevels);
  }

  void _play(int index, LevelMode mode) => unawaited(context.push(playPath(game.id, index, mode: mode)));

  @override
  Widget build(BuildContext context) {
    final g = ref.watch(progressProvider).peekGame(game.id) ?? GameProgress();
    final bonus = game.bonusWorld;
    final classic = _world == kLevelWorlds && bonus != null;
    final theme = classic ? WorldTheme(bonus.name, P.sand, P.ink) : WorldThemes.of(game.category, _world);
    return PixelScaffold(
      title: game.title.toUpperCase(),
      accent: game.category.accent,
      scroll: false,
      padding: EdgeInsets.zero,
      actions: [
        PixelIconButton(
          icon: Sprites.question,
          semanticLabel: 'How to play',
          onPressed: () => showPixelDialog<void>(
            context,
            title: 'HOW TO PLAY',
            body: PixelText(game.howToPlay, height: 2),
            actions: [PixelButton(label: 'OK', onPressed: () => Navigator.of(context).pop())],
          ),
        ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 62,
            child: ListView(
              controller: _picker,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              children: [
                for (var w = 0; w < kLevelWorlds; w++)
                  _WorldChip(
                    label: '${w + 1}',
                    accent: WorldThemes.of(game.category, w).accent,
                    selected: w == _world,
                    open: WorldRules.isOpen(g, w, mode: _mode),
                    done: WorldRules.gateCleared(g, w, mode: _mode),
                    onTap: () => _pick(w),
                  ),
                if (bonus != null)
                  _WorldChip(
                    label: bonus.name[0].toUpperCase(),
                    accent: P.sand,
                    selected: classic,
                    open: true,
                    done: false,
                    onTap: () => _pick(kLevelWorlds),
                  ),
              ],
            ),
          ),
          Expanded(
            child: ColoredBox(
              color: pc(theme.ground),
              child: SingleChildScrollView(
                controller: _scroll,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                      child: _WorldBanner(
                        game: game,
                        progress: g,
                        theme: theme,
                        world: classic ? null : _world,
                        mode: classic ? LevelMode.classic : _mode,
                      ),
                    ),
                    _ModeRow(
                      game: game,
                      progress: g,
                      today: dateKey(ref.read(clockProvider)()),
                      hard: _hard,
                      onHard: _toggleHard,
                    ),
                    if (classic)
                      _WorldPath(
                        game: game,
                        progress: g,
                        first: 0,
                        count: bonus.count,
                        mode: LevelMode.classic,
                        theme: theme,
                        onPlay: _play,
                      )
                    else
                      _WorldPath(
                        game: game,
                        progress: g,
                        first: _world * kWorldLevels,
                        count: kWorldLevels,
                        mode: _mode,
                        theme: theme,
                        onPlay: _play,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WorldChip extends StatelessWidget {
  const _WorldChip({
    required this.label,
    required this.accent,
    required this.selected,
    required this.open,
    required this.done,
    required this.onTap,
  });

  static const width = 54.0;

  final String label;
  final int accent;
  final bool selected;
  final bool open;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 6),
    child: SizedBox(
      width: width - 6,
      child: PixelButton(
        color: selected ? pc(accent) : pc(P.ink),
        semanticLabel: 'World $label${open ? '' : ', locked'}',
        onPressed: onTap,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: open
              ? PixelText(label, size: 10, color: selected ? pc(_onColor(accent)) : pc(done ? accent : P.white))
              : const SpriteView(Sprites.lock, cell: 2),
        ),
      ),
    ),
  );
}

/// Black or white, whichever reads better on palette colour [c].
int _onColor(int c) => pc(c).computeLuminance() > 0.35 ? P.navy : P.white;

/// Name, progress and stars of a World, and what opens the next one.
class _WorldBanner extends StatelessWidget {
  const _WorldBanner({
    required this.game,
    required this.progress,
    required this.theme,
    required this.world,
    required this.mode,
  });

  final MiniGame game;
  final GameProgress progress;
  final WorldTheme theme;

  /// Null for the hand-made World.
  final int? world;
  final LevelMode mode;

  @override
  Widget build(BuildContext context) {
    final w = world;
    final count = w == null ? game.bonusWorld!.count : kWorldLevels;
    final first = w == null ? 0 : w * kWorldLevels;
    final records = [for (var i = 0; i < count; i++) progress.record(mode, first + i)];
    final stars = records.fold(0, (a, r) => a + (r?.stars ?? 0));
    final cleared = records.where((r) => r?.cleared ?? false).length;
    final open = w == null || WorldRules.isOpen(progress, w, mode: mode);
    final String? hint;
    if (w == null) {
      hint = 'The levels made by hand.';
    } else if (!open) {
      hint = w == 0
          ? 'Clear all ten Gates first.'
          : 'Clear the Gate of World $w and earn ${WorldRules.starsToPass} stars there.';
    } else if (w < kLevelWorlds - 1 && !WorldRules.passed(progress, w, mode: mode)) {
      hint = stars < WorldRules.starsToPass
          ? 'Next World: the Gate and ${WorldRules.starsToPass} stars.'
          : 'Next World: clear the Gate.';
    } else {
      hint = null;
    }
    return PixelPanel(
      border: pc(theme.accent),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SpriteView(game.iconSprite, cell: 2),
              const SizedBox(width: 10),
              Expanded(child: PixelText(theme.name.toUpperCase(), size: 10, color: pc(theme.accent))),
              const SpriteView(Sprites.star, cell: 1.5),
              const SizedBox(width: 4),
              PixelText('$stars/${count * 3}', color: pc(P.yellow)),
            ],
          ),
          const SizedBox(height: 8),
          PixelBar(value: cleared / count, color: pc(theme.accent), height: 9),
          if (hint != null) ...[const SizedBox(height: 8), PixelText(hint, size: 7, color: pc(P.grey))],
          if (mode == LevelMode.normal) ...[const SizedBox(height: 10), _RankLine(stars: progress.totals.total)],
        ],
      ),
    );
  }
}

/// The rank in this game and the stars wanted for the next one.
class _RankLine extends StatelessWidget {
  const _RankLine({required this.stars});

  final int stars;

  @override
  Widget build(BuildContext context) {
    final rank = Mastery.forStars(stars);
    final next = rank.next;
    return Row(
      children: [
        RankMedal(rank),
        const SizedBox(width: 8),
        Expanded(
          child: PixelText(
            next == null ? rank.label : '${rank == Mastery.none ? 'NO RANK' : rank.label}, NEXT ${next.label}',
            size: 7,
            color: pc(rank == Mastery.none ? P.grey : rank.color),
            maxLines: 1,
          ),
        ),
        PixelText(next == null ? '$stars' : '$stars/${next.stars}', size: 7),
      ],
    );
  }
}

/// Other ways to play the game.
class _ModeRow extends StatelessWidget {
  const _ModeRow({
    required this.game,
    required this.progress,
    required this.today,
    required this.hard,
    required this.onHard,
  });

  final MiniGame game;
  final GameProgress progress;
  final int today;
  final bool hard;
  final VoidCallback onHard;

  @override
  Widget build(BuildContext context) {
    final calm = game.category == GameCategory.calm;
    final own = hasOwnEndless(game);
    final endless = WorldRules.endlessOpen(progress, ownRun: own);
    final best = own ? progress.endlessBest : progress.record(LevelMode.endless, 0)?.bestScore ?? 0;
    final done = progress.record(LevelMode.daily, today)?.cleared ?? false;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          PixelButton(
            label: 'DAILY',
            icon: done ? Sprites.check : Sprites.calendar,
            color: pc(P.slate),
            onPressed: () => context.push(playPath(game.id, today, mode: LevelMode.daily)),
          ),
          PixelButton(
            label: !endless
                ? 'ENDLESS'
                : best > 0
                ? 'ENDLESS $best'
                : 'ENDLESS!',
            icon: endless ? Sprites.infinity : Sprites.lock,
            color: pc(P.blue),
            semanticLabel: endless ? 'Endless, best run $best' : 'Endless, opens with the Gate of World 3',
            onPressed: !endless ? null : () => context.push(own ? '/play/${game.id}/-1' : '/run/endless/${game.id}'),
          ),
          if (calm && game.hasEndlessMode)
            PixelButton(
              label: 'ZEN',
              icon: Sprites.infinity,
              color: pc(P.slate),
              onPressed: () => context.push('/play/${game.id}/-1'),
            ),
          if (WorldRules.hardOpen(progress))
            PixelButton(
              label: hard ? 'NORMAL' : 'HARD MODE',
              icon: Sprites.flame,
              color: pc(hard ? P.slate : P.red),
              onPressed: onHard,
            ),
        ],
      ),
    );
  }
}

/// The path through the levels of one World, winding from top to bottom.
class _WorldPath extends StatelessWidget {
  const _WorldPath({
    required this.game,
    required this.progress,
    required this.first,
    required this.count,
    required this.mode,
    required this.theme,
    required this.onPlay,
  });

  /// Distance between two levels.
  static const step = 76.0;
  static const _node = 58.0;

  final MiniGame game;
  final GameProgress progress;
  final int first;
  final int count;
  final LevelMode mode;
  final WorldTheme theme;
  final void Function(int index, LevelMode mode) onPlay;

  bool _open(int i) => mode == LevelMode.classic
      ? i == 0 || (progress.record(mode, i - 1)?.cleared ?? false)
      : WorldRules.levelOpen(progress, i, mode: mode);

  @override
  Widget build(BuildContext context) {
    final next = mode == LevelMode.classic ? -1 : WorldRules.nextLevel(progress, mode: mode);
    return LayoutBuilder(
      builder: (context, c) {
        Offset at(int i) =>
            Offset(c.maxWidth / 2 + math.sin(i * 0.85) * math.min(120, c.maxWidth / 2 - 54), 48 + i * step);
        return SizedBox(
          height: 48 + count * step + 20,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _PathPainter([for (var i = 0; i < count; i++) at(i)], theme, game.category, first),
                ),
              ),
              for (var i = 0; i < count; i++)
                Positioned(
                  left: at(i).dx - _size(first + i) / 2,
                  top: at(i).dy - _size(first + i) / 2,
                  width: _size(first + i),
                  height: _size(first + i),
                  child: _LevelNode(
                    index: first + i,
                    gate: _gate(first + i),
                    record: progress.record(mode, first + i),
                    unlocked: _open(first + i),
                    current: first + i == next,
                    theme: theme,
                    onTap: () => onPlay(first + i, mode),
                  ),
                ),
              if (mode != LevelMode.classic)
                for (var i = 0; i < count; i++)
                  if (_twists(first + i) case final twists when twists.isNotEmpty)
                    Positioned(
                      left:
                          at(i).dx +
                          (at(i).dx > c.maxWidth / 2 ? -_size(first + i) / 2 - 28 : _size(first + i) / 2 + 6),
                      top: at(i).dy - 12.0 * twists.length,
                      child: Column(children: [for (final m in twists) ModifierBadge(m, cell: 2)]),
                    ),
            ],
          ),
        );
      },
    );
  }

  bool _gate(int i) => mode != LevelMode.classic && isGateLevel(i);
  double _size(int i) => _gate(i) ? _node + 18 : _node;
  List<LevelModifier> _twists(int i) => LevelConfig.world(game, i, hard: mode == LevelMode.hard).modifiers;
}

class _PathPainter extends CustomPainter {
  _PathPainter(this.points, this.theme, this.category, this.seed);

  final List<Offset> points;
  final WorldTheme theme;
  final GameCategory category;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final stone = pixelPaint(pc(theme.accent).withValues(alpha: 0.55));
    for (var i = 1; i < points.length; i++) {
      for (var n = 1; n < 7; n++) {
        final p = Offset.lerp(points[i - 1], points[i], n / 7)!;
        canvas.drawRect(Rect.fromLTWH(p.dx.roundToDouble() - 3, p.dy.roundToDouble() - 3, 6, 6), stone);
      }
    }
    // Things on the free side of the path.
    final rng = SeededRng(seed * 71 + 9);
    final things = [for (final s in MapSprites.of(category)) recolored(s, '4', theme.accent.toRadixString(16))];
    final faded = pixelPaint(const Color(0x8CFFFFFF));
    for (final p in points) {
      final s = rng.pick(things);
      final left = p.dx > size.width / 2;
      final x = left ? rng.range(10, 50).toDouble() : size.width - 40 - rng.range(0, 40);
      final y = p.dy + rng.range(-20, 20);
      SpriteAtlas.instance.draw(canvas, s, x.roundToDouble(), y.roundToDouble(), scale: 3, paint: faded);
    }
  }

  @override
  bool shouldRepaint(_PathPainter old) => old.theme != theme || old.seed != seed || old.points.first != points.first;
}

class _LevelNode extends StatelessWidget {
  const _LevelNode({
    required this.index,
    required this.gate,
    required this.record,
    required this.unlocked,
    required this.current,
    required this.theme,
    required this.onTap,
  });

  final int index;
  final bool gate;
  final LevelRecord? record;
  final bool unlocked;
  final bool current;
  final WorldTheme theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final stars = record?.stars ?? 0;
    final color = !unlocked ? P.ink : (current ? theme.accent : P.slate);
    return PixelButton(
      color: pc(color),
      onPressed: unlocked ? onTap : null,
      semanticLabel: '${gate ? 'Gate, level' : 'Level'} ${index + 1}, ${unlocked ? '$stars stars' : 'locked'}',
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (gate) ...[
              SpriteView(ModifierSprites.gate, cell: 1.5, opacity: unlocked ? 1 : 0.5),
              const SizedBox(height: 2),
            ],
            if (unlocked)
              PixelText('${index + 1}', size: 10, color: pc(_onColor(color)))
            else if (!gate)
              const SpriteView(Sprites.lock, cell: 2),
            const SizedBox(height: 4),
            if (unlocked) StarRow(earned: stars, cell: 1),
          ],
        ),
      ),
    );
  }
}
