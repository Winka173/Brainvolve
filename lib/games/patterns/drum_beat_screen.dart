import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/audio/feedback_audio.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'beat_pad.dart';
import 'drum_beat_rules.dart';
import 'drum_beat_session.dart';

class DrumBeatScreen extends StatelessWidget {
  const DrumBeatScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final DrumBeatStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<DrumBeatRun, DrumBeatSession, DrumBeatConflict>(
      initialSeed: initialSeed,
      title: copy.drumBeatTitle,
      introduction: copy.drumBeatIntro,
      resultTitle: copy.drumBeatResult,
      resultSummary: (copy, run) => copy.drumBeatSummary(run.points),
      tierDescription: (index) {
        final tier = DrumBeatTier.values[index];
        return copy.drumBeatScope(tier.rounds, tier.notes, tier.stepMs);
      },
      practice: () => DrumBeatRun(DrumBeatDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeDrumBeat,
        latest: store.latestDrumBeat,
        start: (seed, tier) =>
            store.startDrumBeat(seed: seed, tier: DrumBeatTier.values[tier]),
        save: (session, action, elapsed) =>
            store.saveDrumBeat(session, action, activeMs: elapsed),
        saveTime: store.saveDrumBeatTime,
        discard: store.discardDrumBeat,
      ),
    );
  }
}

/// The board of each round, for the Play button outside it.
final _drums = <int, GlobalKey<_DrumState>>{};
final _running = ValueNotifier(false);

PlayRound _play(
  BuildContext context,
  DrumBeatRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final board = _drums[run.round] ??= GlobalKey();
  final graded = PlayAsk(
    copy.drumBeatAccuracy((100 * run.roundAccuracy).round()),
  );
  final ready = PlayAsk(copy.drumBeatReady);
  return PlayRound(
    // It never changes while the rhythm runs: nothing may distract then.
    ask: run.reviewing ? graded : ready,
    asks: [ready, graded, PlayAsk(copy.drumBeatAccuracy(100))],
    said: run.reviewing
        ? saidVerdict(context, run.correct, graded.title)
        : null,
    minBoard: 300,
    hold: 2400,
    action: ValueListenableBuilder(
      valueListenable: _running,
      builder: (context, running, _) => FilledButton.icon(
        onPressed: act == null || running || run.reviewing
            ? null
            : () => board.currentState?._start(),
        icon: const Icon(Icons.play_arrow_rounded),
        label: Text(copy.drumBeatStart),
      ),
    ),
    board: BufferedRoundInput(
      key: ValueKey(run.round),
      run: run,
      send: act,
      builder: (context, queue) => _Drum(key: board, run: run, send: queue),
    ),
  );
}

/// Plays one pattern: a count-in of two steps, then eight steps with the
/// notes marked. Each note is settled once tapped or once its window passes,
/// so actions arrive one at a time and in order. A frame rebuilds nothing;
/// the track is painted again when the step changes or a note is settled.
class _Drum extends StatefulWidget {
  const _Drum({super.key, required this.run, required this.send});

  final DrumBeatRun run;
  final ValueChanged<String> send;

  @override
  State<_Drum> createState() => _DrumState();
}

class _DrumState extends State<_Drum> with SingleTickerProviderStateMixin {
  static const lead = 2;
  late final DrumPattern pattern = widget.run.pattern;
  late final _clock =
      AnimationController(
          vsync: this,
          // The beat is the game: it keeps its time with reduced motion.
          animationBehavior: AnimationBehavior.preserve,
          duration: Duration(
            milliseconds:
                pattern.stepMs * (lead + DrumPattern.steps) +
                DrumBeatRun.window,
          ),
        )
        ..addListener(_tick)
        ..addStatusListener((status) {
          if (!status.isAnimating) {
            _step.value = -99;
            _running.value = false;
            if (mounted) setState(() {});
          }
        });
  var _settled = 0;

  /// The step that sounds, -2 and -1 in the count-in.
  final _step = ValueNotifier(-99);

  /// How far off each settled note was, null where it was missed.
  late final _marks = ValueNotifier<List<int?>>(widget.run.offsets);

  int get _now => (_clock.value * _clock.duration!.inMilliseconds).round();
  int _noteTime(int k) => (lead + pattern.notes[k]) * pattern.stepMs;

  @override
  void initState() {
    super.initState();
    // Resume mid-pattern after a reload: notes already scored stay settled.
    _settled = widget.run.offsets.length;
  }

  void _start() {
    if (_clock.isAnimating) return;
    _running.value = true;
    setState(() {});
    _clock.forward(from: 0);
  }

  void _settle(int? offset) {
    _settled++;
    _marks.value = [..._marks.value, offset];
    widget.send(
      offset == null
          ? DrumBeatRun.missAction
          : DrumBeatRun.offsetAction(offset),
    );
  }

  void _tick() {
    if (!_clock.isAnimating) return;
    // A click on every step, count-in included, keeps the beat audible.
    final step = _now ~/ pattern.stepMs - lead;
    if (step != _step.value && step < DrumPattern.steps) {
      _step.value = step;
      FeedbackAudio.drum(context, hit: false);
    }
    while (_settled < pattern.notes.length &&
        _now > _noteTime(_settled) + DrumBeatRun.window) {
      _settle(null);
    }
  }

  void _hit() {
    if (!_clock.isAnimating) return;
    final now = _now;
    FeedbackAudio.drum(context, hit: true);
    HapticFeedback.lightImpact();
    for (var k = _settled; k < pattern.notes.length; k++) {
      final offset = now - _noteTime(k);
      if (offset.abs() > DrumBeatRun.window) continue;
      // Earlier notes left behind count as missed.
      while (_settled < k) {
        _settle(null);
      }
      _settle(offset);
      return;
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    _step.dispose();
    _marks.dispose();
    if (_running.value) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _running.value = false,
      );
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final run = widget.run;
    final offsets = run.offsets;
    final track = Semantics(
      container: true,
      label: [
        copy.drumBeatPattern(pattern.notes.map((s) => s + 1).join(', ')),
        if (run.reviewing)
          for (final offset in offsets)
            offset == null ? copy.drumBeatMissed : copy.drumBeatOffset(offset),
      ].join('; '),
      child: ExcludeSemantics(
        child: PlayWell(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: RepaintBoundary(
              child: CustomPaint(
                size: Size.infinite,
                painter: _TrackPainter(
                  pattern: pattern,
                  step: _step,
                  marks: _marks,
                  tone: PlayTheme.of(context),
                  style: playText(context, 14, height: 1),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    final drum = Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 300, maxHeight: 300),
        child: AspectRatio(
          aspectRatio: 1,
          child: BeatPad(
            round: true,
            label: copy.drumBeatDrum,
            onHit: _clock.isAnimating ? _hit : null,
            child: (ink) => CellIcon(Icons.music_note_rounded, ink, size: .4),
          ),
        ),
      ),
    );
    return PlayFrame.sideways(context)
        ? Row(
            spacing: 16,
            children: [
              Expanded(flex: 3, child: track),
              Expanded(flex: 2, child: drum),
            ],
          )
        : Column(
            children: [
              Expanded(
                flex: 4,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 200),
                  child: track,
                ),
              ),
              const SizedBox(height: 18),
              Expanded(flex: 7, child: drum),
            ],
          );
  }
}

/// Eight steps in two bars of four; the notes stand up, the light runs over
/// them and each settled note keeps its mark.
class _TrackPainter extends CustomPainter {
  _TrackPainter({
    required this.pattern,
    required this.step,
    required this.marks,
    required this.tone,
    required this.style,
  }) : super(repaint: Listenable.merge([step, marks]));

  final DrumPattern pattern;
  final ValueNotifier<int> step;
  final ValueNotifier<List<int?>> marks;
  final PlayTone tone;
  final TextStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    const count = DrumPattern.steps;
    final wide = size.width / count;
    final now = step.value;
    const foot = 24.0;
    final high = size.height - foot;
    for (var s = 0; s < count; s++) {
      final note = pattern.notes.indexOf(s);
      final done = note >= 0 && note < marks.value.length;
      final ms = done ? marks.value[note] : null;
      final good = done && ms != null;
      final tall = note >= 0 ? high : high * .42;
      final rect = Rect.fromLTWH(
        s * wide + 3,
        (high - tall) / 2,
        wide - 6,
        tall,
      );
      final face = done
          ? good
                ? PlayTone.right
                : PlayTone.wrong
          : s == now
          ? PlayTone.lit
          : note >= 0
          ? PlayTone.pop
          : tone.ground;
      canvas
        ..save()
        ..translate(rect.left, rect.top);
      SlabPainter(
        face: face,
        depth: note >= 0 ? 5 : 0,
        sink: note >= 0 && s != now ? 0 : 1,
        radius: 10,
        outline: tone.outline,
      ).paint(canvas, rect.size);
      canvas.restore();
      // The light also rings the step, so a settled note shows it too.
      if (s == now) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(rect.inflate(1), const Radius.circular(11)),
          Paint()
            ..color = tone.ink
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.5,
        );
      }
      if (note >= 0) {
        final c = rect.center;
        if (!done) {
          canvas.drawCircle(c, 6, Paint()..color = PlayTone.onFace);
        } else {
          final pen = Paint()
            ..color = PlayTone.onVerdict
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeWidth = 4;
          canvas.drawPath(
            good
                ? (Path()..addPolygon([
                    c + const Offset(-8, 0),
                    c + const Offset(-2, 7),
                    c + const Offset(9, -6),
                  ], false))
                : (Path()
                    ..moveTo(c.dx - 7, c.dy - 7)
                    ..lineTo(c.dx + 7, c.dy + 7)
                    ..moveTo(c.dx - 7, c.dy + 7)
                    ..lineTo(c.dx + 7, c.dy - 7)),
            pen,
          );
        }
      }
      // Below: the number of the step, or how far off the beat it was.
      final text = !done
          ? '${s + 1}'
          : ms == null
          ? '–'
          : ms > 0
          ? '+$ms'
          : '$ms'.replaceFirst('-', '−');
      paintLabel(
        canvas,
        Offset((s + .5) * wide, size.height - 9),
        text,
        style.copyWith(color: tone.ink),
      );
    }
    // The count-in, over the track.
    if (now == -2 || now == -1) {
      final c = Offset(size.width / 2, high / 2);
      canvas.drawCircle(c, 34, Paint()..color = PlayTone.onFace);
      paintLabel(
        canvas,
        c,
        '${-now}',
        style.copyWith(color: PlayTone.lit, fontSize: 40),
      );
    }
  }

  @override
  bool shouldRepaint(_TrackPainter old) =>
      old.tone != tone || old.pattern != pattern;
}
