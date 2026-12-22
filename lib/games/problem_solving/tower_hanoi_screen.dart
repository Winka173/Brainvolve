import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'machine_round.dart';
import 'tower_hanoi_rules.dart';
import 'tower_hanoi_session.dart';

class TowerOfHanoiScreen extends StatelessWidget {
  const TowerOfHanoiScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final HanoiStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<HanoiRun, HanoiSession, HanoiConflict>(
      initialSeed: initialSeed,
      title: copy.hanoiTitle,
      introduction: copy.hanoiIntro,
      resultTitle: copy.hanoiResult,
      resultSummary: (copy, run) =>
          copy.hanoiScoreDetails(run.moves, run.puzzle.minimum, run.undoCount),
      tierDescription: (index) {
        final disks = HanoiTier.values[index].disks;
        return copy.hanoiTier(disks, (1 << disks) - 1);
      },
      practice: () => HanoiRun(const HanoiPuzzle.practice()),
      playRound: _play,
      showRoundProgress: false,
      actions: (
        active: store.activeHanoi,
        latest: store.latestHanoi,
        start: (seed, tier) =>
            store.startHanoi(seed: seed, tier: HanoiTier.values[tier]),
        save: (session, action, elapsed) =>
            store.saveHanoi(session, action, activeMs: elapsed),
        saveTime: store.saveHanoiTime,
        discard: store.discardHanoi,
      ),
    );
  }
}

PlayRound _play(BuildContext context, HanoiRun run, ValueChanged<String>? act) {
  final copy = AppLocalizations.of(context);
  final prompt = copy.hanoiPrepare(run.puzzle.goal + 1);
  return machineRound(
    context,
    run: run,
    act: act,
    prompt: prompt,
    solved: copy.hanoiSolved,
    failed: prompt,
    note: copy.hanoiScoreDetails(run.moves, run.puzzle.minimum, run.undoCount),
    undo: (copy.hanoiUndo, HanoiRun.undo),
    minBoard: 260,
    board: (send, press) => _Pegs(run: run, send: run.reviewing ? null : send),
  );
}

/// The three pegs. A tap lifts the top disk of a peg, the next one sets it
/// down.
class _Pegs extends StatefulWidget {
  const _Pegs({required this.run, required this.send});

  final HanoiRun run;
  final ValueChanged<String>? send;

  @override
  State<_Pegs> createState() => _PegsState();
}

class _PegsState extends State<_Pegs> {
  int? _from;
  var _illegal = false;

  @override
  void didUpdateWidget(_Pegs old) {
    super.didUpdateWidget(old);
    final from = _from;
    if (from != null && widget.run.pegs[from].isEmpty) _from = null;
  }

  void _pick(int peg) {
    final run = widget.run, from = _from;
    if (from == null || from == peg) {
      setState(() {
        _from = from == null && run.pegs[peg].isNotEmpty ? peg : null;
        _illegal = false;
      });
    } else if (!run.canSubmitMove(from, peg)) {
      setState(() => _illegal = true);
    } else {
      setState(() {
        _from = null;
        _illegal = false;
      });
      widget.send?.call(HanoiRun.command(from, peg));
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final tone = PlayTheme.of(context);
    final run = widget.run;
    final pegs = run.pegs;
    final disks = run.puzzle.tier.disks;
    Rect column(Size size, int peg) =>
        Rect.fromLTWH(peg * size.width / 3, 0, size.width / 3, size.height);
    return Column(
      children: [
        Expanded(
          child: PlayScene(
            aspect: .92,
            painter: (size, tone) =>
                _PegPainter(tone: tone, goal: run.puzzle.goal, from: _from),
            layers: (size) {
              final high = _PegPainter.step(size, disks);
              final wide = size.width / 3 - 10;
              return [
                for (var disk = 1; disk <= disks; disk++)
                  for (final (peg, stack) in pegs.indexed)
                    if (stack.contains(disk))
                      () {
                        final level = stack.indexOf(disk);
                        final up = _from == peg && level == stack.length - 1;
                        final width =
                            wide * (.42 + .58 * (disk - 1) / (disks - 1));
                        return PlayMover(
                          key: ValueKey(disk),
                          place: (peg, level, up),
                          rect: Rect.fromLTWH(
                            column(size, peg).center.dx - width / 2,
                            up
                                ? 6
                                : _PegPainter.floor(size) - high * (level + 1),
                            width,
                            high - 3,
                          ),
                          child: SceneSlab(
                            face: up ? PlayTone.lit : PlayTone.letter(disk),
                            radius: high * .3,
                            child: CellText('$disk', PlayTone.onFace),
                          ),
                        );
                      }(),
              ];
            },
            spots: (size) => [
              for (final (peg, stack) in pegs.indexed)
                SceneSpot(
                  at: column(size, peg).deflate(2),
                  selected: _from == peg,
                  label:
                      copy.hanoiPeg(
                        peg + 1,
                        stack.isEmpty
                            ? copy.hanoiEmpty
                            : copy.hanoiStack(stack.join(', ')),
                      ) +
                      (peg == run.puzzle.goal ? copy.hanoiGoalSuffix : ''),
                  onTap: widget.send == null ? null : () => _pick(peg),
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: SizedBox(
                      height: 34,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          spacing: 4,
                          children: [
                            Text(
                              '${peg + 1}',
                              textScaler: TextScaler.noScaling,
                              style: playText(
                                context,
                                22,
                                display: true,
                                color: tone.ink,
                              ),
                            ),
                            if (peg == run.puzzle.goal)
                              Icon(
                                Icons.flag_rounded,
                                color: tone.ink,
                                size: 26,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        BoardNote(
          run.reviewing
              ? null
              : _illegal
              ? copy.hanoiIllegal
              : _from != null
              ? copy.hanoiPickDestination
              : copy.hanoiPickSource,
        ),
      ],
    );
  }
}

/// Three posts on their plates; the goal's plate is solid ink.
class _PegPainter extends CustomPainter {
  const _PegPainter({
    required this.tone,
    required this.goal,
    required this.from,
  });

  final PlayTone tone;
  final int goal;
  final int? from;

  static double floor(Size size) => size.height - 46;

  /// Height of a disk with its gap; the lifted one hangs over the posts.
  static double step(Size size, int disks) {
    final room = (floor(size) - 60) / (disks + .5);
    return room > 62 ? 62 : room;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final ground = floor(size);
    for (var peg = 0; peg < 3; peg++) {
      final x = (peg + .5) * size.width / 3;
      final ink = Paint()
        ..color = tone.ink.withValues(
          alpha: peg == goal || tone.outline != null ? 1 : .42,
        );
      canvas
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(x - 5, 62, x + 5, ground + 2),
            const Radius.circular(5),
          ),
          ink,
        )
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              peg * size.width / 3 + 4,
              ground,
              size.width / 3 - 8,
              8,
            ),
            const Radius.circular(4),
          ),
          ink,
        );
    }
  }

  @override
  bool shouldRepaint(_PegPainter old) =>
      old.tone != tone || old.goal != goal || old.from != from;
}
