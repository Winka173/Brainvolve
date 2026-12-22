import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/audio/feedback_audio.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'beat_pad.dart';
import 'rhythm_pattern_rules.dart';
import 'rhythm_pattern_session.dart';

class RhythmPatternScreen extends StatelessWidget {
  const RhythmPatternScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final RhythmPatternStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      RhythmPatternRun,
      RhythmPatternSession,
      RhythmPatternConflict
    >(
      initialSeed: initialSeed,
      title: copy.rhythmPatternTitle,
      introduction: copy.rhythmPatternIntro,
      resultTitle: copy.rhythmPatternResult,
      resultSummary: (copy, run) =>
          copy.colorPatternSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = RhythmPatternTier.values[index];
        return copy.rhythmPatternScope(
          tier.rounds,
          tier.measures,
          tier.slots,
          tier.period,
        );
      },
      practice: () => RhythmPatternRun(RhythmPatternDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeRhythmPattern,
        latest: store.latestRhythmPattern,
        start: (seed, tier) => store.startRhythmPattern(
          seed: seed,
          tier: RhythmPatternTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveRhythmPattern(session, action, activeMs: elapsed),
        saveTime: store.saveRhythmPatternTime,
        discard: store.discardRhythmPattern,
      ),
    );
  }
}

/// Spoken form of a measure: hit or rest on each subdivision.
String measureText(AppLocalizations copy, Measure measure, int slots) => [
  for (var slot = 0; slot < slots; slot++)
    hit(measure, slot) ? copy.rhythmPatternHit : copy.rhythmPatternRest,
].join(' ');

PlayRound _play(
  BuildContext context,
  RhythmPatternRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final puzzle = run.puzzle;
  final asks = [
    PlayAsk(copy.rhythmPatternPrompt),
    PlayAsk(copy.colorPatternCorrect),
    PlayAsk(copy.colorPatternIncorrect),
  ];
  return PlayRound(
    ask:
        asks[!run.reviewing
            ? 0
            : run.correct
            ? 1
            : 2],
    asks: asks,
    said: run.reviewing
        ? saidVerdict(
            context,
            run.correct,
            copy.rhythmPatternAnswer(
              measureText(copy, puzzle.answer, puzzle.slots),
            ),
          )
        : null,
    minBoard: 400,
    hold: 1300,
    board: BufferedRoundInput(
      key: ValueKey(run.round),
      run: run,
      send: act,
      builder: (context, queue) => _Rhythm(run: run, send: queue),
    ),
  );
}

/// The row with its gap, the measures to choose from and the drum to play
/// the missing one on. Taps are aligned to the player's first tap and judged
/// by [RhythmTapJudge]; only the verdict is saved.
class _Rhythm extends StatefulWidget {
  const _Rhythm({required this.run, required this.send});

  final RhythmPatternRun run;
  final ValueChanged<String> send;

  @override
  State<_Rhythm> createState() => _RhythmState();
}

class _RhythmState extends State<_Rhythm> {
  final _clock = Stopwatch();
  final _taps = <int>[];
  final _beats = <Timer>[];

  /// The slot of the row that sounds now; -1 while it is quiet.
  final _sounding = ValueNotifier(-1);
  var _playing = false;

  @override
  void dispose() {
    _quiet();
    _sounding.dispose();
    super.dispose();
  }

  void _quiet() {
    for (final beat in _beats) {
      beat.cancel();
    }
    _beats.clear();
  }

  @override
  void didUpdateWidget(_Rhythm old) {
    super.didUpdateWidget(old);
    if (widget.run.reviewing && _playing) {
      _quiet();
      _sounding.value = -1;
      _playing = false;
    }
  }

  /// Every beat has a timer of its own, all set at the start, so a late one
  /// never pushes the others.
  void _listen() {
    final puzzle = widget.run.puzzle, slots = puzzle.slots;
    setState(() => _playing = true);
    for (var at = 0; at < puzzle.row.length * slots; at++) {
      void play() {
        _sounding.value = at;
        final measure = at ~/ slots;
        if (measure != puzzle.blank && hit(puzzle.row[measure], at % slots)) {
          unawaited(FeedbackAudio.playMemoryTone('memory_bell_3'));
        }
      }

      at == 0
          ? play()
          : _beats.add(
              Timer(Duration(milliseconds: at * RhythmTapJudge.slotMs), play),
            );
    }
    _beats.add(
      Timer(
        Duration(
          milliseconds: puzzle.row.length * slots * RhythmTapJudge.slotMs,
        ),
        () {
          _sounding.value = -1;
          setState(() => _playing = false);
        },
      ),
    );
  }

  void _tap() {
    if (_taps.isEmpty) {
      _clock
        ..reset()
        ..start();
    }
    final at = _clock.elapsedMilliseconds;
    setState(() => _taps.add(at));
  }

  void _check() {
    final puzzle = widget.run.puzzle;
    final aligned = RhythmTapJudge.align(puzzle.answer, puzzle.slots, _taps);
    widget.send(
      RhythmTapJudge.matches(puzzle.answer, puzzle.slots, aligned)
          ? RhythmPatternRun.tapMatchAction
          : RhythmPatternRun.tapMissAction,
    );
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final run = widget.run, puzzle = run.puzzle;
    final open = !run.reviewing;
    final face = PlayTheme.of(context).face(run.round);
    final row = _Row(run: run, sounding: _sounding, face: face);
    final choices = Column(
      spacing: 9,
      children: [
        for (var at = 0; at < puzzle.choices.length; at += 2)
          Expanded(
            child: Row(
              spacing: 9,
              children: [
                // An odd one stands in the middle.
                if (at + 1 == puzzle.choices.length) const Spacer(),
                for (final i in [
                  at,
                  if (at + 1 < puzzle.choices.length) at + 1,
                ])
                  Expanded(
                    flex: 2,
                    child: PlayPiece(
                      quick: true,
                      steady: true,
                      face: face,
                      look: gradedLook(
                        i,
                        answer: puzzle.answerIndex,
                        chosen: run.selected,
                      ),
                      label: copy.colorRushOption(
                        i + 1,
                        measureText(copy, puzzle.choices[i], puzzle.slots),
                      ),
                      tapKey: ValueKey('pick-$i'),
                      onTap: open
                          ? () => widget.send(RhythmPatternRun.answerAction(i))
                          : null,
                      content: (look, ink) => PieceSeal(
                        look: look,
                        shrink: false,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: CustomPaint(
                            size: Size.infinite,
                            painter: _BeatsPainter(
                              puzzle.choices[i],
                              puzzle.slots,
                              ink,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                if (at + 1 == puzzle.choices.length) const Spacer(),
              ],
            ),
          ),
      ],
    );
    PadKey key(IconData icon, String label, VoidCallback? tap) => PadKey(
      icon: icon,
      label: label,
      face: PlayTone.plain,
      onTap: open ? tap : null,
    );
    final drum = Column(
      children: [
        BoardNote(open ? copy.rhythmTapHelp(RhythmTapJudge.slotMs) : null),
        SizedBox(
          height: 66,
          child: Row(
            spacing: 8,
            textDirection: TextDirection.ltr,
            children: [
              Expanded(
                flex: 2,
                child: PlayPad(
                  rows: [
                    [
                      key(
                        Icons.volume_up_rounded,
                        copy.rhythmListen,
                        _playing ? null : _listen,
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                flex: 5,
                child: BeatPad(
                  label: copy.rhythmTap(_taps.length),
                  onHit: open ? _tap : null,
                  child: (ink) => FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Row(
                        spacing: 6,
                        children: [
                          Icon(Icons.touch_app_rounded, color: ink, size: 26),
                          Text(
                            copy.rhythmTap(_taps.length),
                            style: playText(context, 19, color: ink),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                flex: 4,
                child: PlayPad(
                  rows: [
                    [
                      key(
                        Icons.backspace_outlined,
                        copy.rhythmTapClear,
                        _taps.isEmpty ? null : () => setState(_taps.clear),
                      ),
                      key(
                        Icons.check_rounded,
                        copy.rhythmTapCheck,
                        _taps.isEmpty ? null : _check,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
    if (PlayFrame.sideways(context)) {
      return Row(
        spacing: 14,
        children: [
          Expanded(child: row),
          Expanded(
            child: Column(
              children: [
                Expanded(child: choices),
                drum,
              ],
            ),
          ),
        ],
      );
    }
    final rows = (puzzle.row.length / 2).ceil();
    return LayoutBuilder(
      builder: (context, box) {
        final rest = box.maxHeight - 66 - 80 - 14;
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              flex: rows * 5,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: rows * 74),
                child: row,
              ),
            ),
            const SizedBox(height: 14),
            Flexible(
              flex: (puzzle.choices.length / 2).ceil() * 6,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: math.max(120, math.min(200, rest * .5)),
                ),
                child: choices,
              ),
            ),
            drum,
          ],
        );
      },
    );
  }
}

/// The measures one after the other, two beside each other.
class _Row extends StatelessWidget {
  const _Row({required this.run, required this.sounding, required this.face});

  final RhythmPatternRun run;
  final ValueNotifier<int> sounding;
  final Color face;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final puzzle = run.puzzle;
    final tone = PlayTheme.of(context);
    Widget measure(int i) {
      final blank = i == puzzle.blank;
      final shown = !blank || run.reviewing;
      final right = blank && run.reviewing;
      final ink = right
          ? PlayTone.onVerdict
          : blank
          ? PlayTone.onFace
          : tone.ink;
      return CustomPaint(
        painter: SlabPainter(
          face: right
              ? PlayTone.right
              : blank
              ? PlayTone.lit
              : tone.well,
          depth: 0,
          radius: 13,
          sink: 1,
          outline: tone.outline,
        ),
        child: !shown
            ? CellText('?', ink, size: .7)
            : Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                child: RepaintBoundary(
                  child: CustomPaint(
                    size: Size.infinite,
                    painter: _BeatsPainter(
                      puzzle.row[i],
                      puzzle.slots,
                      ink,
                      sounding: sounding,
                      from: i * puzzle.slots,
                    ),
                  ),
                ),
              ),
      );
    }

    return Semantics(
      container: true,
      label: [
        for (final (i, measure) in puzzle.row.indexed)
          copy.rhythmPatternMeasure(
            i + 1,
            i == puzzle.blank
                ? copy.colorPatternBlank
                : measureText(copy, measure, puzzle.slots),
          ),
      ].join('; '),
      excludeSemantics: true,
      child: Column(
        spacing: 7,
        children: [
          for (var at = 0; at < puzzle.row.length; at += 2)
            Expanded(
              child: Row(
                spacing: 7,
                textDirection: TextDirection.ltr,
                children: [
                  for (final i in [at, at + 1])
                    Expanded(
                      child: i < puzzle.row.length
                          ? measure(i)
                          : const SizedBox(),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// A measure: a bar for a beat, a dot for a rest, the off-beats lower.
class _BeatsPainter extends CustomPainter {
  _BeatsPainter(
    this.measure,
    this.slots,
    this.ink, {
    this.sounding,
    this.from = 0,
  }) : super(repaint: sounding);

  final Measure measure;
  final int slots;
  final Color ink;
  final ValueNotifier<int>? sounding;
  final int from;

  @override
  void paint(Canvas canvas, Size size) {
    final step = size.width / slots;
    final wide = math.min(step * .56, 20.0);
    for (var slot = 0; slot < slots; slot++) {
      final x = (slot + .5) * step;
      final now = sounding?.value == from + slot;
      final paint = Paint()..color = now ? PlayTone.lit : ink;
      if (!hit(measure, slot)) {
        canvas.drawCircle(
          Offset(x, size.height / 2),
          now ? 6 : 3.5,
          paint..color = now ? PlayTone.lit : ink.withValues(alpha: .55),
        );
        continue;
      }
      final high =
          math.min(size.height, 44) * (slot.isEven || slots == 4 ? 1 : .72);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(x, size.height / 2),
            width: now ? wide + 4 : wide,
            height: high.toDouble(),
          ),
          Radius.circular(wide / 2),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_BeatsPainter old) =>
      old.measure != measure || old.ink != ink || old.from != from;
}
