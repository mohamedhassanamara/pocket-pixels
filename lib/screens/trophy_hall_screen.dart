import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pocket_pixels/core/pixel/pixel.dart';
import 'package:pocket_pixels/games/adventure/epilogue.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_game.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_rules.dart';
import 'package:pocket_pixels/games/adventure/shared/campaign_spec.dart';
import 'package:pocket_pixels/games/adventure/shared/scene.dart';
import 'package:pocket_pixels/games/adventure/shared/sprite_tools.dart';
import 'package:pocket_pixels/meta/shop.dart';
import 'package:pocket_pixels/progress/player_profile.dart';
import 'package:pocket_pixels/progress/progress_controller.dart';
import 'package:pocket_pixels/screens/adventure_screen.dart';
import 'package:pocket_pixels/screens/widgets/pixel_scaffold.dart';

/// Everything achieved in the eight campaigns.
class TrophyHallScreen extends ConsumerStatefulWidget {
  const TrophyHallScreen({super.key});

  @override
  ConsumerState<TrophyHallScreen> createState() => _TrophyHallScreenState();
}

class _TrophyHallScreenState extends ConsumerState<TrophyHallScreen> {
  /// The campaign whose times are unfolded.
  String? _open;

  @override
  Widget build(BuildContext context) {
    final p = ref.watch(progressProvider);
    final games = campaigns;
    int sum(int Function(CampaignGame g) of) => games.fold(0, (a, g) => a + of(g));
    final cleared = sum((g) => p.peekCampaign(g.id)?.endingSeen ?? false ? 1 : 0);
    final bosses = sum((g) => CampaignRules.bossesBeaten(p.peekCampaign(g.id)));
    final secrets = sum((g) => CampaignRules.secretsFound(p.peekCampaign(g.id)));
    final allSecrets = sum((g) => CampaignRules.secretsTotal(g.spec));
    final done = games.fold<double>(0, (a, g) => a + CampaignRules.completion(p.peekCampaign(g.id))) / games.length;
    return PixelScaffold(
      title: 'TROPHY HALL',
      accent: pc(P.yellow),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PixelPanel(
            border: pc(P.yellow),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _Fact('CAMPAIGNS CLEARED', '$cleared/${games.length}'),
                _Fact('BOSSES DEFEATED', '$bosses/${games.length * kWorlds}'),
                _Fact('SECRETS FOUND', '$secrets/$allSecrets'),
                const SizedBox(height: 6),
                PixelBar(value: done, color: pc(P.yellow), height: 12),
                const SizedBox(height: 6),
                PixelText('${(done * 100).floor()}% of all stars', size: 6, color: pc(P.grey), align: TextAlign.center),
              ],
            ),
          ),
          const SizedBox(height: 10),
          const EpilogueButton(),
          for (final g in games)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: _Shelf(
                game: g,
                profile: p,
                open: _open == g.id,
                onTap: () => setState(() => _open = _open == g.id ? null : g.id),
              ),
            ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.name, this.value);

  final String name;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      children: [
        Expanded(child: PixelText(name, size: 7, color: pc(P.grey))),
        const SizedBox(width: 8),
        PixelText(value),
      ],
    ),
  );
}

/// Opens the secret story once all campaigns are cleared.
class EpilogueButton extends ConsumerWidget {
  const EpilogueButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(progressProvider);
    if (!epilogueOpen(p)) {
      return PixelText('Clear all eight, and somebody will knock...', color: pc(P.grey), align: TextAlign.center);
    }
    final seen = p.owned.contains(Shop.goldenCartridge);
    return PixelButton(
      label: seen ? 'THE EIGHT MEET' : 'KNOCK, KNOCK!',
      color: pc(seen ? P.slate : P.orange),
      onPressed: () => Navigator.of(context).push(
        PageRouteBuilder<void>(
          transitionDuration: Duration.zero,
          pageBuilder: (context, _, _) => Scaffold(
            body: SafeArea(
              child: PixelViewport(
                child: ScenePlayer(
                  scenes: epilogue(),
                  still: p.settings.reduceMotion,
                  onDone: () {
                    ref.read(progressProvider.notifier).finishEpilogue();
                    Navigator.of(context).pop();
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Shelf extends StatelessWidget {
  const _Shelf({required this.game, required this.profile, required this.open, required this.onTap});

  final CampaignGame game;
  final PlayerProfile profile;
  final bool open;
  final VoidCallback onTap;

  static String _clock(int ms) {
    final s = (ms / 1000).round();
    return '${s ~/ 60}:${'${s % 60}'.padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final c = profile.peekCampaign(game.id);
    final levels = profile.peekGame(game.id)?.levels;
    final spec = game.spec;
    final times = [for (final s in spec.stages) levels?[s.index]?.bestTimeMs];
    final all = times.every((t) => t != null) ? times.fold(0, (a, t) => a + t!) : null;
    final done = CampaignRules.completion(c);
    return PixelPanel(
      border: c?.endingSeen ?? false ? pc(P.yellow) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              CartridgeArt(game: game, scale: 0.75, golden: profile.cartridge == Shop.goldenCartridge),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PixelText(game.title.toUpperCase(), color: game.category.accent),
                    const SizedBox(height: 5),
                    PixelText('${(done * 100).floor()}%', size: 7),
                    const SizedBox(height: 4),
                    PixelText(
                      '${CampaignRules.secretsFound(c)}/${CampaignRules.secretsTotal(spec)} ${spec.secretName}',
                      size: 6,
                      color: pc(P.grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (i, w) in spec.worlds.indexed)
                BossPortrait(boss: w.boss, beaten: CampaignRules.bossBeaten(c, i)),
            ],
          ),
          const SizedBox(height: 10),
          PixelButton(label: open ? 'HIDE TIMES' : 'BEST TIMES', color: pc(P.slate), onPressed: onTap),
          if (open) ...[
            const SizedBox(height: 8),
            _Fact('ALL STAGES', all == null ? '-' : _clock(all)),
            for (final s in spec.stages) _Fact(s.label, times[s.index] == null ? '-' : _clock(times[s.index]!)),
            for (final s in spec.postStages)
              if (c?.records[s.mode!.recordKey(s.variant)] case final num v)
                _Fact(s.name.toUpperCase(), s.mode!.record == RecordKind.time ? _clock(v.toInt()) : '$v'),
          ],
        ],
      ),
    );
  }
}

/// A beaten boss, or only its shadow.
class BossPortrait extends StatelessWidget {
  const BossPortrait({required this.boss, required this.beaten, super.key});

  final BossSpec boss;
  final bool beaten;

  static final Map<Sprite, Sprite> _shadows = Map.identity();

  @override
  Widget build(BuildContext context) {
    final sprite = beaten
        ? boss.sprite
        : _shadows[boss.sprite] ??= recolored(boss.sprite, '0123456789abcdef', '2' * 16);
    return Semantics(
      label: beaten ? '${boss.name}, defeated' : 'A boss you have not beaten',
      child: SizedBox(
        width: 84,
        child: Column(
          children: [
            Container(
              height: 64,
              width: 84,
              padding: const EdgeInsets.all(4),
              color: pc(beaten ? P.slate : P.ink),
              child: FittedBox(child: SpriteView(sprite, cell: 2)),
            ),
            const SizedBox(height: 4),
            PixelText(
              beaten ? boss.name : '???',
              size: 6,
              color: pc(beaten ? P.white : P.grey),
              align: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
