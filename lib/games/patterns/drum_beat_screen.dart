import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/audio/feedback_audio.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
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
      buildBoard: (context, run, act) => [
        _Drum(key: ValueKey('drum-${run.round}'), run: run, act: act),
      ],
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

/// Plays one pattern: a count-in of two steps, then eight steps with the
/// notes lit. Each note is settled once tapped or once its window passes,
/// so actions arrive one at a time and in order.
class _Drum extends StatefulWidget {
  const _Drum({super.key, required this.run, required this.act});

  final DrumBeatRun run;
  final ValueChanged<String>? act;

  @override
  State<_Drum> createState() => _DrumState();
}

class _DrumState extends State<_Drum> with SingleTickerProviderStateMixin {
  static const lead = 2;
  late final DrumPattern pattern = widget.run.pattern;
  late final _clock = AnimationController(
    vsync: this,
    duration: Duration(
      milliseconds:
          pattern.stepMs * (lead + DrumPattern.steps) + DrumBeatRun.window,
    ),
  )..addListener(_tick);
  var _settled = 0;
  var _flash = 0;
  var _lastStep = -99;

  int get _now => (_clock.value * _clock.duration!.inMilliseconds).round();
  int _noteTime(int k) => (lead + pattern.notes[k]) * pattern.stepMs;

  @override
  void initState() {
    super.initState();
    // Resume mid-pattern after a reload: notes already scored stay settled.
    _settled = widget.run.offsets.length;
  }

  void _send(String action) {
    final act = widget.act;
    if (act != null && widget.run.canApply(action)) act(action);
  }

  void _tick() {
    // A click on every step, count-in included, keeps the beat audible.
    final step = _now ~/ pattern.stepMs;
    if (step != _lastStep && step < lead + DrumPattern.steps) {
      _lastStep = step;
      FeedbackAudio.drum(context, hit: false);
    }
    while (_settled < pattern.notes.length &&
        _now > _noteTime(_settled) + DrumBeatRun.window) {
      _settled++;
      _send(DrumBeatRun.missAction);
    }
    setState(() {});
  }

  void _hit() {
    if (!_clock.isAnimating) return;
    HapticFeedback.lightImpact();
    FeedbackAudio.drum(context, hit: true);
    setState(() => _flash++);
    for (var k = _settled; k < pattern.notes.length; k++) {
      final offset = _now - _noteTime(k);
      if (offset.abs() > DrumBeatRun.window) continue;
      // Earlier notes left behind count as missed.
      while (_settled < k) {
        _settled++;
        _send(DrumBeatRun.missAction);
      }
      _settled++;
      _send(DrumBeatRun.offsetAction(offset));
      return;
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final run = widget.run;
    final step = _clock.isAnimating ? _now ~/ pattern.stepMs - lead : -1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: ChoiceHeading(
            run.reviewing
                ? copy.drumBeatAccuracy((100 * run.roundAccuracy).round())
                : _clock.isAnimating
                ? copy.drumBeatPlaying
                : copy.drumBeatReady,
          ),
        ),
        const SizedBox(height: 12),
        Semantics(
          label: copy.drumBeatPattern(
            pattern.notes.map((s) => s + 1).join(', '),
          ),
          excludeSemantics: true,
          child: Row(
            children: [
              for (var s = 0; s < DrumPattern.steps; s++)
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 90),
                    margin: const EdgeInsets.all(3),
                    height: 44,
                    decoration: BoxDecoration(
                      color: s == step
                          ? scheme.primary
                          : pattern.notes.contains(s)
                          ? scheme.primaryContainer
                          : scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(10),
                      border: pattern.notes.contains(s)
                          ? Border.all(color: scheme.primary, width: 2)
                          : null,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (!run.reviewing && !_clock.isAnimating && widget.act != null)
          FilledButton.icon(
            onPressed: () => _clock.forward(from: 0),
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(copy.drumBeatStart),
          )
        else if (!run.reviewing)
          Center(
            child: Semantics(
              button: true,
              label: copy.drumBeatDrum,
              onTap: _hit,
              excludeSemantics: true,
              child: GestureDetector(
                onTapDown: (_) => _hit(),
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(_flash),
                  tween: Tween(begin: .9, end: 1),
                  duration: const Duration(milliseconds: 160),
                  builder: (context, t, child) =>
                      Transform.scale(scale: t, child: child),
                  child: Container(
                    width: 150,
                    height: 150,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xfff97316),
                      border: Border.all(
                        color: const Color(0xff9a3412),
                        width: 6,
                      ),
                    ),
                    child: const Icon(
                      Icons.music_note_rounded,
                      size: 56,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (run.reviewing) ...[
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 6,
            children: [
              for (final o in run.offsets)
                Chip(
                  label: Text(
                    o == null ? copy.drumBeatMissed : copy.drumBeatOffset(o),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
