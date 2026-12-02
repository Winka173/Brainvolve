import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/hidden_study_interval.dart';
import '../language/word_builder_rules.dart';
import 'word_recall_rules.dart';
import 'word_recall_session.dart';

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
    final language = Localizations.localeOf(context).languageCode == 'vi'
        ? WordLanguage.vietnamese
        : WordLanguage.english;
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
      buildBoard: _board,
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

List<Widget> _board(
  BuildContext context,
  WordRecallRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final theme = Theme.of(context);
  return switch (run.phase) {
    WordRecallPhase.read => [
      ChoiceHeading(copy.wordRecallStudy),
      const SizedBox(height: 8),
      Text(copy.wordRecallStudyHelp),
      const SizedBox(height: 14),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [for (final word in run.words) _WordPill(word)],
      ),
      const SizedBox(height: 18),
      FilledButton(
        onPressed: act == null ? null : () => act(WordRecallRun.hideAction),
        child: Text(copy.wordRecallHide),
      ),
    ],
    WordRecallPhase.delay => [
      HiddenStudyInterval(
        duration: run.deck.delay,
        heading: copy.wordRecallHidden,
        waiting: copy.wordRecallWait,
        ready: copy.wordRecallReady,
        revealLabel: copy.wordRecallStart,
        reveal: act == null ? null : () => act(WordRecallRun.beginAction),
      ),
    ],
    WordRecallPhase.recall => [
      _RecallEntry(key: ValueKey(run.round), run: run, act: act),
    ],
    WordRecallPhase.review => [
      ChoiceHeading(
        copy.wordRecallCount(run.recalled.length, run.words.length),
      ),
      const SizedBox(height: 12),
      for (final word in run.words)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Text(
            run.recalled.contains(word)
                ? copy.wordRecallRecalled(word)
                : copy.wordRecallMissed(word),
            style: theme.textTheme.titleMedium,
          ),
        ),
      const SizedBox(height: 10),
      Text(copy.wordRecallSubmitted, style: theme.textTheme.titleSmall),
      const SizedBox(height: 4),
      if (run.entered.isEmpty) Text(copy.wordRecallNone),
      Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [for (final word in run.entered) _WordPill(word)],
      ),
    ],
  };
}

class _WordPill extends StatelessWidget {
  const _WordPill(this.word);

  final String word;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        border: Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Text(word, style: theme.textTheme.titleMedium),
      ),
    );
  }
}

class _RecallEntry extends StatefulWidget {
  const _RecallEntry({super.key, required this.run, required this.act});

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
        ChoiceHeading(copy.wordRecallEnter),
        const SizedBox(height: 8),
        Text(copy.wordRecallSlots(_accepted, run.words.length)),
        if (!full) ...[
          const SizedBox(height: 12),
          TextField(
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
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: widget.act == null ? null : _submit,
            child: Text(copy.wordRecallAdd),
          ),
        ],
        if (run.entered.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [for (final word in run.entered) _WordPill(word)],
          ),
        ],
        const SizedBox(height: 14),
        FilledButton(
          onPressed: widget.act == null || _draft.text.trim().isNotEmpty
              ? null
              : () => widget.act?.call(WordRecallRun.finishAction),
          child: Text(copy.wordRecallGrade),
        ),
      ],
    );
  }
}
