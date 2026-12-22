import 'dart:async';

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/play/play.dart';
import '../framework/choice_training_screen.dart';
import '../language/word_builder_rules.dart';
import 'word_recall_rules.dart';
import 'word_recall_session.dart';
import '../language/language_choice.dart';

class WordRecallScreen extends StatelessWidget {
  const WordRecallScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final WordRecallStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final language = languageForLocale(
      Localizations.localeOf(context),
      WordBoard.languages,
    );
    return ChoiceTrainingScreen<
      WordRecallRun,
      WordRecallSession,
      WordRecallConflict
    >(
      initialSeed: initialSeed,
      title: copy.wordRecallTitle,
      introduction: copy.wordRecallIntro,
      resultTitle: copy.wordRecallResult,
      resultSummary: (copy, run) =>
          copy.wordRecallCount(run.hits, run.opportunities),
      tierDescription: (index) {
        final tier = WordRecallTier.values[index];
        return copy.wordRecallScope(tier.rounds, tier.words, tier.delaySeconds);
      },
      practice: () => WordRecallRun(WordRecallDeck.practice(language)),
      playRound: _play,
      actions: (
        active: store.activeWordRecall,
        latest: store.latestWordRecall,
        start: (seed, tier) => store.startWordRecall(
          seed: seed,
          tier: WordRecallTier.values[tier],
          language: language,
        ),
        save: (session, action, elapsed) =>
            store.saveWordRecall(session, action, activeMs: elapsed),
        saveTime: store.saveWordRecallTime,
        discard: store.discardWordRecall,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  WordRecallRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);

  final phase = run.phase;
  final typing =
      phase == WordRecallPhase.recall &&
      MediaQuery.viewInsetsOf(context).bottom > 0;
  final brief = typing || PlayAsk.tight(context);
  Widget words(List<String> words, {Color? face}) => PlayFlow(
    texts: words,
    size: 38,
    height: 70,
    gap: 10,
    rtl: Directionality.of(context) == TextDirection.rtl,
    builder: (context, i, font) => PlayPiece(
      order: i,
      face: face ?? PlayTheme.of(context).face(run.round),
      label: words[i],
      content: (look, ink) => PieceText(
        words[i],
        color: ink,
        size: font,
        pad: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      ),
    ),
  );
  return switch (phase) {
    WordRecallPhase.read => PlayRound(
      ask: PlayAsk(
        copy.wordRecallStudy,
        note: copy.wordRecallStudyHelp,
        brief: brief,
      ),
      minBoard: run.words.length * 42.0 + 60,
      action: FilledButton(
        onPressed: act == null ? null : () => act(WordRecallRun.hideAction),
        child: Text(copy.wordRecallHide, textAlign: TextAlign.center),
      ),
      board: words(run.words),
    ),
    WordRecallPhase.delay => PlayRound(
      ask: PlayAsk(copy.wordRecallHidden, brief: brief),
      minBoard: 260,
      board: _Delay(
        key: ValueKey(run.round),
        duration: run.deck.delay,
        begin: act == null ? null : () => act(WordRecallRun.beginAction),
      ),
    ),
    WordRecallPhase.recall => PlayRound(
      ask: PlayAsk(
        copy.wordRecallEnter,
        note: copy.wordRecallSlots(run.entered.length, run.words.length),
        brief: brief,
      ),
      minBoard: typing ? 150 : 170 + run.words.length * 42.0,
      board: _RecallEntry(
        key: ValueKey(run.round),
        run: run,
        act: act,
        typing: typing,
        words: words,
      ),
    ),
    WordRecallPhase.review => PlayRound(
      ask: PlayAsk(
        copy.wordRecallCount(run.recalled.length, run.words.length),
        brief: brief,
      ),
      said: copy.wordRecallCount(run.recalled.length, run.words.length),
      // The words are there to read.
      auto: false,
      minBoard: 220,
      board: Center(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              PlayLines(
                run.words,
                marks: [
                  for (final word in run.words) run.recalled.contains(word),
                ],
                labels: [
                  for (final word in run.words)
                    run.recalled.contains(word)
                        ? copy.wordRecallRecalled(word)
                        : copy.wordRecallMissed(word),
                ],
              ),
              PlayTitle(copy.wordRecallSubmitted, size: 19),
              PlayText(
                run.entered.isEmpty
                    ? copy.wordRecallNone
                    : run.entered.join(' · '),
              ),
            ],
          ),
        ),
      ),
    ),
  };
}

/// The wait between reading and writing. Nothing moves, so it disturbs
/// nothing.
class _Delay extends StatefulWidget {
  const _Delay({super.key, required this.duration, required this.begin});

  final Duration duration;
  final VoidCallback? begin;

  @override
  State<_Delay> createState() => _DelayState();
}

class _DelayState extends State<_Delay> {
  late final Timer _timer;
  var _ready = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.duration, () => setState(() => _ready = true));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          children: [
            Center(
              child: PlayDot(
                mood: _ready ? DotMood.watch : DotMood.asleep,
                size: 92,
              ),
            ),
            Semantics(
              liveRegion: true,
              child: Text(
                _ready ? copy.wordRecallReady : copy.wordRecallWait,
                textAlign: TextAlign.center,
                style: playText(context, 17),
              ),
            ),
            FilledButton(
              onPressed: _ready ? widget.begin : null,
              child: Text(copy.wordRecallStart, textAlign: TextAlign.center),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecallEntry extends StatefulWidget {
  const _RecallEntry({
    super.key,
    required this.run,
    required this.act,
    required this.typing,
    required this.words,
  });

  /// The system keyboard is open: only the field is left.
  final bool typing;
  final Widget Function(List<String> words, {Color? face}) words;

  final WordRecallRun run;
  final ValueChanged<String>? act;

  @override
  State<_RecallEntry> createState() => _RecallEntryState();
}

class _RecallEntryState extends State<_RecallEntry> {
  final _draft = TextEditingController();
  late int _accepted;
  String? _error;

  @override
  void initState() {
    super.initState();
    _accepted = widget.run.entered.length;
  }

  @override
  void didUpdateWidget(_RecallEntry oldWidget) {
    super.didUpdateWidget(oldWidget);
    final count = widget.run.entered.length;
    if (_accepted != count) {
      _accepted = count;
      _draft.clear();
      _error = null;
    }
  }

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  void _submit() {
    final act = widget.act;
    if (act == null || _accepted >= widget.run.words.length) return;
    final copy = AppLocalizations.of(context);
    final spelling = RecallSpelling.clean(_draft.text, widget.run.language);
    if (spelling == null) {
      setState(() => _error = copy.wordRecallInvalid);
      return;
    }
    if (!widget.run.canApply(spelling)) {
      setState(() => _error = copy.wordRecallDuplicate);
      return;
    }
    act(spelling);
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final run = widget.run;
    final full = _accepted >= run.words.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!full)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Expanded(
                child: TextField(
                  controller: _draft,
                  keyboardType: TextInputType.text,
                  textInputAction: TextInputAction.done,
                  textCapitalization: TextCapitalization.none,
                  autocorrect: false,
                  enableSuggestions: false,
                  smartQuotesType: SmartQuotesType.disabled,
                  onEditingComplete: () {},
                  onSubmitted: (_) => _submit(),
                  onChanged: (_) => setState(() => _error = null),
                  decoration: InputDecoration(
                    labelText: copy.wordRecallField,
                    errorText: _error,
                    errorMaxLines: 3,
                  ),
                ),
              ),
              IconButton.filled(
                onPressed: widget.act == null ? null : _submit,
                constraints: const BoxConstraints.tightFor(
                  width: 56,
                  height: 56,
                ),
                icon: Icon(
                  Icons.add_rounded,
                  color: Theme.of(context).colorScheme.onPrimary,
                  semanticLabel: copy.wordRecallAdd,
                ),
              ),
            ],
          ),
        const SizedBox(height: 12),
        Expanded(
          child: widget.typing
              ? const SizedBox()
              : widget.words(run.entered, face: PlayTone.plain),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: widget.act == null || _draft.text.trim().isNotEmpty
              ? null
              : () => widget.act?.call(WordRecallRun.finishAction),
          child: Text(copy.wordRecallGrade, textAlign: TextAlign.center),
        ),
      ],
    );
  }
}
