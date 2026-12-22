import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'signal_watch_rules.dart';
import 'signal_watch_session.dart';

class SignalWatchScreen extends StatefulWidget {
  const SignalWatchScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final SignalWatchStore store;

  @override
  State<SignalWatchScreen> createState() => _SignalWatchScreenState();
}

class _SignalWatchScreenState extends State<SignalWatchScreen> {
  var _mode = SignalWatchMode.stepped;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final store = widget.store;
    return ChoiceTrainingScreen<
      SignalWatchRun,
      SignalWatchSession,
      SignalWatchConflict
    >(
      initialSeed: widget.initialSeed,
      title: copy.signalWatchTitle,
      introduction: copy.signalWatchIntro,
      resultTitle: copy.signalWatchResult,
      resultSummary: (copy, run) =>
          copy.signalWatchSummary(run.detections, run.misses, run.falseAlarms),
      tierDescription: (index) {
        final tier = SignalWatchTier.values[index];
        return copy.signalWatchScope(tier.blocks, tier.length);
      },
      setupExtra: _modePicker,
      practice: () =>
          SignalWatchRun(SignalWatchDeck.practice(), SignalWatchMode.stepped),
      playRound: _play,
      advanceLabel: (copy, _) => copy.signalWatchNextBlock,
      showRoundProgress: false,
      actions: (
        active: store.activeSignalWatch,
        latest: store.latestSignalWatch,
        start: (seed, tier) => store.startSignalWatch(
          seed: seed,
          tier: SignalWatchTier.values[tier],
          mode: _mode,
        ),
        save: (session, action, elapsed) =>
            store.saveSignalWatch(session, action, activeMs: elapsed),
        saveTime: store.saveSignalWatchTime,
        discard: store.discardSignalWatch,
      ),
    );
  }

  Widget _modePicker(BuildContext context, bool locked) {
    final copy = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChoiceHeading(copy.signalWatchPace),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final mode in SignalWatchMode.values)
              ChoiceChip(
                selected: _mode == mode,
                label: Text(
                  mode == SignalWatchMode.stepped
                      ? copy.signalWatchStepped
                      : copy.signalWatchTimed,
                ),
                onSelected: locked ? null : (_) => setState(() => _mode = mode),
              ),
          ],
        ),
      ],
    );
  }
}

PlayRound _play(
  BuildContext context,
  SignalWatchRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final total = run.stream.length;
  final brief = PlayAsk.tight(context);
  if (run.reviewing) {
    final outcomes = run.outcomes;
    int count(SignalOutcome of) => outcomes.where((item) => item == of).length;
    final summary = copy.signalWatchSummary(
      count(SignalOutcome.detected),
      count(SignalOutcome.missed),
      count(SignalOutcome.interference),
    );
    return PlayRound(
      ask: PlayAsk(summary),
      said: saidVerdict(context, run.correct, summary),
      auto: false,
      figure: '$total/$total',
      progress: 1,
      board: RecallReview([
        for (final (index, outcome) in outcomes.indexed)
          if (_reviewLabel(copy, outcome) case final label?)
            (
              right: outcome == SignalOutcome.detected,
              lead: CustomPaint(
                painter: _MarkPainter(run.stream[index].mark, PlayTone.onFace),
              ),
              title: null,
              chosen: null,
              answer: copy.signalWatchReviewCue(
                index + 1,
                _name(copy, run.stream[index].mark),
                label,
              ),
              reason: null,
            ),
      ]),
    );
  }
  final ask = PlayAsk(
    copy.signalWatchBlock(run.round + 1, run.roundCount),
    brief: brief,
    note: run.showing && brief
        ? null
        : run.timed
        ? copy.signalWatchTimedHelp
        : copy.signalWatchStepHelp,
  );
  Widget mark(SignalMark mark) => CustomPaint(
    size: Size.infinite,
    painter: _MarkPainter(mark, PlayTone.onFace),
  );
  return PlayRound(
    ask: ask,
    minBoard: 290,
    figure: '${run.cueIndex + 1}/$total',
    figureLabel: copy.signalWatchPosition(run.cueIndex + 1, total),
    progress: run.cueIndex / total,
    action: run.showing
        ? null
        : FilledButton(
            autofocus: true,
            onPressed: act == null
                ? null
                : () => act(SignalWatchRun.showAction),
            child: Text(copy.signalWatchStart, textAlign: TextAlign.center),
          ),
    board: PlayStream(
      item: (run.round, run.cueIndex),
      live: run.showing,
      pinned: PinnedTarget(
        title: copy.signalWatchTarget('').replaceAll(RegExp(r'[\s:：·]+$'), ''),
        label: copy.signalWatchTarget(_name(copy, SignalMark.doubleBeacon)),
        child: mark(SignalMark.doubleBeacon),
      ),
      cue: CuePiece(aspect: 1.35, child: mark(run.cue.mark)),
      cueLabel: copy.signalWatchCue(_name(copy, run.cue.mark)),
      empty: const CuePiece.empty(aspect: 1.35),
      count: run.timed ? 1 : 2,
      face: PlayTheme.of(context).face(run.round),
      option: (i) =>
          (look, ink) => PieceText(
            i == 1
                ? copy.signalWatchNextCue
                : run.marked
                ? copy.signalWatchMarked
                : copy.signalWatchMark,
            color: ink,
            size: 28,
          ),
      optionLabel: (i) => i == 1
          ? copy.signalWatchNextCue
          : run.marked
          ? copy.signalWatchMarked
          : copy.signalWatchMark,
      look: (i) => i == 0 && run.marked ? PieceLook.lit : PieceLook.idle,
      keys: {
        LogicalKeyboardKey.keyD: 0,
        if (!run.timed) LogicalKeyboardKey.keyN: 1,
      },
      left: run.timed ? Duration(milliseconds: run.remainingMs) : null,
      onExpire: act == null ? null : () => act(SignalWatchRun.endCueAction),
      busy: act == null,
      onAnswer: (i) {
        if (i == 1) {
          act?.call(SignalWatchRun.endCueAction);
        } else if (!run.marked) {
          act?.call(SignalWatchRun.markAction);
        }
      },
    ),
  );
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.mark, this.color);

  final SignalMark mark;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const origin = Offset.zero;
    canvas.translate(size.width / 2, size.height / 2);
    final scale = size.height / 54;
    canvas.scale(scale);
    final stroke = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final fill = Paint()..color = color;
    switch (mark) {
      case SignalMark.doubleBeacon || SignalMark.singleBeacon:
        final triangle = Path()
          ..moveTo(0, -18)
          ..lineTo(21, 16)
          ..lineTo(-21, 16)
          ..close();
        canvas.drawPath(triangle, stroke);
        if (mark == SignalMark.doubleBeacon) {
          canvas.drawCircle(const Offset(-4.5, 7), 2.25, fill);
          canvas.drawCircle(const Offset(4.5, 7), 2.25, fill);
        } else {
          canvas.drawCircle(const Offset(0, 7), 2.25, fill);
        }
      case SignalMark.twinDots:
        canvas.drawCircle(const Offset(-7, 0), 4, fill);
        canvas.drawCircle(const Offset(7, 0), 4, fill);
      case SignalMark.wave:
        final wave = Path()
          ..moveTo(-22, 3)
          ..lineTo(-12, 3)
          ..lineTo(-6, -9)
          ..lineTo(4, 12)
          ..lineTo(10, 3)
          ..lineTo(22, 3);
        canvas.drawPath(wave, stroke);
      case SignalMark.ring:
        canvas.drawCircle(origin, 12, stroke);
        canvas.drawCircle(origin, 2.5, fill);
      case SignalMark.bar:
        const rect = Rect.fromLTWH(-18, -5, 36, 10);
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(2)),
          stroke,
        );
    }
  }

  @override
  bool shouldRepaint(_MarkPainter oldDelegate) =>
      oldDelegate.mark != mark || oldDelegate.color != color;
}

String? _reviewLabel(AppLocalizations copy, SignalOutcome outcome) =>
    switch (outcome) {
      SignalOutcome.detected => copy.signalWatchDetected,
      SignalOutcome.missed => copy.signalWatchMissed,
      SignalOutcome.interference => copy.signalWatchFalseAlarm,
      SignalOutcome.ignored => null,
    };

String _name(AppLocalizations copy, SignalMark mark) => switch (mark) {
  SignalMark.doubleBeacon => copy.signalWatchDouble,
  SignalMark.singleBeacon => copy.signalWatchSingle,
  SignalMark.twinDots => copy.signalWatchDots,
  SignalMark.wave => copy.signalWatchWave,
  SignalMark.ring => copy.signalWatchRing,
  SignalMark.bar => copy.signalWatchBar,
};
