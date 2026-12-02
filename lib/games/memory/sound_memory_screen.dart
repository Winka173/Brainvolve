import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/audio/feedback_audio.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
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
      buildBoard: _board,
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

  List<Widget> _board(
    BuildContext context,
    SoundMemoryRun run,
    ValueChanged<String>? act,
  ) {
    final copy = AppLocalizations.of(context);
    final total = run.puzzle.cues.length;
    final audible = run.deck.mode == SoundMemoryMode.audio;
    return switch (run.phase) {
      CueRecallPhase.show => [
        ChoiceHeading(audible ? copy.soundMemoryListen : copy.soundMemoryWatch),
        const SizedBox(height: 8),
        Text(copy.soundMemoryCueProgress(run.cueIndex + 1, total)),
        const SizedBox(height: 12),
        _SoundCue(
          key: ValueKey((run.round, run.cueIndex)),
          pitch: run.currentCue,
          mode: run.deck.mode,
          voice: run.deck.timbreAt(run.round, run.cueIndex),
          interval: run.deck.cueInterval,
          play: widget.playTone,
          stop: widget.stopTone,
          advance: act == null ? null : () => act(CueRecallRun.nextCue),
        ),
      ],
      CueRecallPhase.recall => [
        ChoiceHeading(copy.soundMemoryRebuild),
        const SizedBox(height: 8),
        Semantics(
          liveRegion: true,
          child: Text(copy.soundMemoryCount(run.answer.length, total)),
        ),
        const SizedBox(height: 12),
        _pitchStrip(context, run.answer),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (index, pitch) in run.puzzle.pad.indexed)
              OutlinedButton(
                onPressed: act != null && run.canApply('$index')
                    ? () {
                        if (audible) {
                          unawaited(
                            widget.playTone(
                              soundMemoryClip(
                                run.deck.timbreAt(run.round, 0),
                                pitch,
                              ),
                            ),
                          );
                        }
                        act('$index');
                      }
                    : null,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(74, 64),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _PitchMark(level: pitch.index + 1, height: 16),
                    const SizedBox(height: 4),
                    Text(copy.soundMemoryPitch(pitch.index + 1)),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: act != null && run.canApply(CueRecallRun.submitAction)
              ? () => act(CueRecallRun.submitAction)
              : null,
          child: Text(copy.soundMemoryCheck),
        ),
        TextButton(
          onPressed: act != null && run.canApply(CueRecallRun.undoAction)
              ? () => act(CueRecallRun.undoAction)
              : null,
          child: Text(copy.soundMemoryUndo),
        ),
      ],
      CueRecallPhase.review => [
        ChoiceHeading(copy.soundMemoryGrade(run.roundHits, total)),
        const SizedBox(height: 12),
        Text(copy.soundMemoryExpected),
        const SizedBox(height: 5),
        _pitchStrip(context, run.puzzle.cues),
        const SizedBox(height: 12),
        Text(copy.soundMemoryEntered),
        const SizedBox(height: 5),
        _pitchStrip(context, run.answer),
      ],
    };
  }
}

String _modeLabel(AppLocalizations copy, SoundMemoryMode mode) =>
    mode == SoundMemoryMode.audio
    ? copy.soundMemoryAudio
    : copy.soundMemoryVisual;

Widget _pitchStrip(BuildContext context, List<TonePitch> pitches) {
  final copy = AppLocalizations.of(context);
  final colors = Theme.of(context).colorScheme;
  return Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      for (final (index, pitch) in pitches.indexed)
        Semantics(
          label: copy.soundMemoryPosition(index + 1, pitch.index + 1),
          excludeSemantics: true,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: colors.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _PitchMark(level: pitch.index + 1, height: 13),
                Text((pitch.index + 1).toString()),
              ],
            ),
          ),
        ),
    ],
  );
}

class _PitchMark extends StatelessWidget {
  const _PitchMark({required this.level, required this.height});

  final int level;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var bar = 1; bar <= 5; bar++)
            Container(
              width: height / 4,
              height: height * (.35 + bar * .13),
              margin: EdgeInsets.only(right: bar == 5 ? 0 : height / 7),
              decoration: BoxDecoration(
                color: bar <= level ? colors.primary : colors.outlineVariant,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
        ],
      ),
    );
  }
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
      setState(() => _finished = true);
      widget.advance?.call();
    });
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
    final colors = Theme.of(context).colorScheme;
    final pitch = widget.pitch.index + 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          liveRegion: _visible && !_audible,
          label: _visible && !_audible ? copy.soundMemoryPitch(pitch) : null,
          excludeSemantics: true,
          child: Container(
            height: 122,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _visible
                  ? colors.primaryContainer
                  : colors.surfaceContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: !_visible
                ? null
                : _audible
                ? Icon(
                    Icons.graphic_eq_rounded,
                    size: 44,
                    color: colors.onPrimaryContainer,
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _PitchMark(level: pitch, height: 42),
                      const SizedBox(height: 6),
                      Text(copy.soundMemoryPitch(pitch)),
                    ],
                  ),
          ),
        ),
        if (_unavailable || (_finished && widget.advance != null)) ...[
          const SizedBox(height: 12),
          if (_unavailable) ...[
            Semantics(
              liveRegion: true,
              child: Text(copy.soundMemoryUnavailable),
            ),
            const SizedBox(height: 8),
          ],
          FilledButton(
            onPressed: _unavailable ? _start : widget.advance,
            child: Text(
              _unavailable ? copy.soundMemoryRetry : copy.soundMemoryContinue,
            ),
          ),
        ],
      ],
    );
  }
}
