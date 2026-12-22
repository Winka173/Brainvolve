import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/audio/feedback_audio.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../framework/cue_recall_run.dart';
import 'sound_memory_rules.dart';
import 'sound_memory_session.dart';

class SoundMemoryScreen extends StatefulWidget {
  const SoundMemoryScreen({
    super.key,
    required this.initialSeed,
    required this.store,
    this.playTone = FeedbackAudio.playMemoryTone,
    this.stopTone = FeedbackAudio.stop,
  });

  final int initialSeed;
  final SoundMemoryStore store;
  final Future<bool> Function(String) playTone;
  final Future<void> Function() stopTone;

  @override
  State<SoundMemoryScreen> createState() => _SoundMemoryScreenState();
}

class _SoundMemoryScreenState extends State<SoundMemoryScreen> {
  SoundMemoryMode _mode = SoundMemoryMode.visual;
  bool _previewFailed = false;
  bool _previewBusy = false;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onInactive: () => unawaited(widget.stopTone()),
      onHide: () => unawaited(widget.stopTone()),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    unawaited(widget.stopTone());
    super.dispose();
  }

  Future<void> _hearSample() async {
    setState(() {
      _previewBusy = true;
      _previewFailed = false;
    });
    final heard = await widget
        .playTone(soundMemoryClip(ToneVoice.soft, TonePitch.middle))
        .timeout(const Duration(seconds: 3), onTimeout: () => false);
    if (!mounted) return;
    setState(() {
      _previewBusy = false;
      _previewFailed = !heard;
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final store = widget.store;
    return ChoiceTrainingScreen<
      SoundMemoryRun,
      SoundMemorySession,
      SoundMemoryConflict
    >(
      initialSeed: widget.initialSeed,
      title: copy.soundMemoryTitle,
      introduction: copy.soundMemoryIntro,
      resultTitle: copy.soundMemoryResult,
      resultSummary: (copy, run) => [
        _modeLabel(copy, run.deck.mode),
        copy.soundMemoryGrade(run.hits, run.opportunities),
      ].join(' · '),
      tierDescription: (index) {
        final tier = SoundMemoryTier.values[index];
        return copy.soundMemoryScope(tier.rounds, tier.shortest, tier.longest);
      },
      setupExtra: _modePicker,
      practice: () => SoundMemoryRun(SoundMemoryDeck.practice(_mode)),
      playRound: _play,
      actions: (
        active: store.activeSoundMemory,
        latest: store.latestSoundMemory,
        start: (seed, tier) => store.startSoundMemory(
          seed: seed,
          tier: SoundMemoryTier.values[tier],
          mode: _mode,
        ),
        save: (session, action, elapsed) =>
            store.saveSoundMemory(session, action, activeMs: elapsed),
        saveTime: store.saveSoundMemoryTime,
        discard: store.discardSoundMemory,
      ),
    );
  }

  Widget _modePicker(BuildContext context, bool locked) {
    final copy = AppLocalizations.of(context);
    final audible = _mode == SoundMemoryMode.audio;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChoiceHeading(copy.soundMemoryPresentation),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final mode in SoundMemoryMode.values)
              ChoiceChip(
                label: Text(_modeLabel(copy, mode)),
                selected: mode == _mode,
                onSelected: locked || _previewBusy
                    ? null
                    : (_) => setState(() {
                        _mode = mode;
                        _previewFailed = false;
                        if (mode == SoundMemoryMode.visual) {
                          unawaited(widget.stopTone());
                        }
                      }),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(audible ? copy.soundMemoryAudioHint : copy.soundMemoryVisualHint),
        if (audible)
          TextButton.icon(
            icon: const Icon(Icons.volume_up_outlined),
            onPressed: locked || _previewBusy ? null : _hearSample,
            label: Text(copy.soundMemorySample),
          ),
        if (audible && _previewFailed)
          Semantics(liveRegion: true, child: Text(copy.soundMemoryUnavailable)),
      ],
    );
  }

  PlayRound _play(
    BuildContext context,
    SoundMemoryRun run,
    ValueChanged<String>? act,
  ) {
    final copy = AppLocalizations.of(context);
    final cues = run.puzzle.cues;
    final total = cues.length;
    final audible = run.deck.mode == SoundMemoryMode.audio;
    final showing = run.phase == CueRecallPhase.show;
    SequenceRow row(List<TonePitch> pitches, {bool judged = false}) =>
        SequenceRow(
          length: total,
          next: !run.reviewing,
          items: [
            for (final (i, pitch) in pitches.indexed)
              (
                content: (ink) => _PitchMark(pitch.index + 1, ink, small: true),
                label: copy.soundMemoryPosition(i + 1, pitch.index + 1),
                face: null,
                look: judged ? placeLook(pitch == cues[i]) : PieceLook.idle,
              ),
          ],
        );
    PlayAsk watch(int index) => PlayAsk(
      audible ? copy.soundMemoryListen : copy.soundMemoryWatch,
      note: copy.soundMemoryCueProgress(index + 1, total),
    );
    PlayAsk enter(int count) => PlayAsk(
      copy.soundMemoryRebuild,
      note: copy.soundMemoryCount(count, total),
    );
    if (run.reviewing) {
      final grade = copy.soundMemoryGrade(run.roundHits, total);
      return PlayRound(
        ask: PlayAsk(grade),
        said: saidVerdict(context, run.correct, grade),
        minBoard: SequenceStage.least,
        board: SequenceReview([
          (copy.soundMemoryExpected, row(cues)),
          (copy.soundMemoryEntered, row(run.answer, judged: true)),
        ]),
        extras: const SizedBox(height: 48),
      );
    }
    return PlayRound(
      ask: showing ? watch(run.cueIndex) : enter(run.answer.length),
      asks: [watch(0), enter(0)],
      minBoard: SequenceStage.least,
      board: SequenceStage(
        places: showing
            ? SequenceRow(
                length: total,
                next: true,
                items: List.filled(run.cueIndex, null),
              )
            : row(run.answer),
        child: showing
            ? _SoundCue(
                key: ValueKey((run.round, run.cueIndex)),
                pitch: run.currentCue,
                mode: run.deck.mode,
                voice: run.deck.timbreAt(run.round, run.cueIndex),
                interval: run.deck.cueInterval,
                play: widget.playTone,
                stop: widget.stopTone,
                advance: act == null ? null : () => act(CueRecallRun.nextCue),
              )
            : SequencePad(
                run: run,
                send: act,
                count: run.puzzle.pad.length,
                enabled: run.answer.length < total,
                before: audible
                    ? (index) => unawaited(
                        widget.playTone(
                          soundMemoryClip(
                            run.deck.timbreAt(run.round, 0),
                            run.puzzle.pad[index],
                          ),
                        ),
                      )
                    : null,
                label: (index) =>
                    copy.soundMemoryPitch(run.puzzle.pad[index].index + 1),
                content: (index, ink) => NamedFace(
                  name: copy.soundMemoryPitch(run.puzzle.pad[index].index + 1),
                  ink: ink,
                  child: _PitchMark(run.puzzle.pad[index].index + 1, ink),
                ),
              ),
      ),
      action: Visibility.maintain(
        visible: !showing,
        child: FilledButton(
          onPressed: act != null && run.canApply(CueRecallRun.submitAction)
              ? () => act(CueRecallRun.submitAction)
              : null,
          child: Text(copy.soundMemoryCheck),
        ),
      ),
      extras: Visibility.maintain(
        visible: !showing,
        child: TextButton(
          onPressed: act != null && run.canApply(CueRecallRun.undoAction)
              ? () => act(CueRecallRun.undoAction)
              : null,
          child: Text(copy.soundMemoryUndo),
        ),
      ),
    );
  }
}

String _modeLabel(AppLocalizations copy, SoundMemoryMode mode) =>
    mode == SoundMemoryMode.audio
    ? copy.soundMemoryAudio
    : copy.soundMemoryVisual;

/// Five bars; as many are filled as the tone is high. A small one has its
/// number under it, because bars alone are hard to count there.
class _PitchMark extends StatelessWidget {
  const _PitchMark(this.level, this.ink, {this.small = false});

  final int level;
  final Color ink;
  final bool small;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: small
        ? PieceText('$level', color: ink, size: 30)
        : Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            textDirection: TextDirection.ltr,
            children: [
              for (var bar = 1; bar <= 5; bar++)
                Container(
                  width: 11,
                  height: 14.0 + bar * 9,
                  margin: EdgeInsets.only(right: bar == 5 ? 0 : 5),
                  decoration: BoxDecoration(
                    color: bar <= level ? ink : ink.withValues(alpha: .18),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
            ],
          ),
  );
}

class _SoundCue extends StatefulWidget {
  const _SoundCue({
    required super.key,
    required this.pitch,
    required this.mode,
    required this.voice,
    required this.interval,
    required this.play,
    required this.stop,
    required this.advance,
  });

  final TonePitch pitch;
  final SoundMemoryMode mode;
  final ToneVoice voice;
  final Duration interval;
  final Future<bool> Function(String) play;
  final Future<void> Function() stop;
  final VoidCallback? advance;

  @override
  State<_SoundCue> createState() => _SoundCueState();
}

class _SoundCueState extends State<_SoundCue> {
  Timer? _blank;
  Timer? _next;
  bool _visible = false;
  bool _unavailable = false;
  bool _finished = false;
  bool _sent = false;
  bool _starting = false;

  bool get _audible => widget.mode == SoundMemoryMode.audio;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_start());
    });
  }

  Future<void> _start() async {
    if (_starting ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    setState(() {
      _starting = true;
      _unavailable = false;
    });
    final heard =
        !_audible ||
        await widget
            .play(soundMemoryClip(widget.voice, widget.pitch))
            .timeout(const Duration(seconds: 3), onTimeout: () => false);
    if (!mounted) return;
    setState(() {
      _starting = false;
      _unavailable = !heard;
      _visible = heard;
    });
    if (!heard) {
      unawaited(widget.stop());
      return;
    }
    final shown = _audible
        ? const Duration(milliseconds: 240)
        : widget.interval - const Duration(milliseconds: 180);
    _blank = Timer(shown, () => setState(() => _visible = false));
    _next = Timer(widget.interval, () {
      _finished = true;
      _send();
    });
  }

  /// Once, as soon as the game can take it.
  void _send() {
    if (!mounted || !_finished || _sent || widget.advance == null) return;
    _sent = true;
    widget.advance!();
  }

  @override
  void didUpdateWidget(_SoundCue old) {
    super.didUpdateWidget(old);
    if (_finished && !_sent && widget.advance != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _send());
    }
  }

  @override
  void dispose() {
    _blank?.cancel();
    _next?.cancel();
    if (_audible) unawaited(widget.stop());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final pitch = widget.pitch.index + 1;
    if (_unavailable) {
      return Center(
        child: SingleChildScrollView(
          child: Column(
            spacing: 14,
            children: [
              Semantics(
                liveRegion: true,
                child: Text(
                  copy.soundMemoryUnavailable,
                  textAlign: TextAlign.center,
                  style: playText(context, 18, height: 1.35),
                ),
              ),
              FilledButton(
                onPressed: _start,
                child: Text(copy.soundMemoryRetry),
              ),
            ],
          ),
        ),
      );
    }
    return SequenceCue(
      shown: _visible,
      label: _audible ? null : copy.soundMemoryPitch(pitch),
      child: _audible
          // The picture says that a tone plays, not which.
          ? const FittedBox(
              child: Icon(Icons.graphic_eq_rounded, color: PlayTone.onFace),
            )
          : NamedFace(
              name: copy.soundMemoryPitch(pitch),
              ink: PlayTone.onFace,
              size: 30,
              child: _PitchMark(pitch, PlayTone.onFace),
            ),
    );
  }
}
