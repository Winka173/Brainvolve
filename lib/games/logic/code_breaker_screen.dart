import 'package:flutter/material.dart';

import '../framework/board_kit.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'code_breaker_rules.dart';
import 'code_breaker_session.dart';

class CodeBreakerScreen extends StatelessWidget {
  const CodeBreakerScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final CodeBreakerStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      CodeBreakerRun,
      CodeBreakerSession,
      CodeBreakerConflict
    >(
      initialSeed: initialSeed,
      title: copy.codeBreakerTitle,
      introduction: copy.codeBreakerIntro,
      resultTitle: copy.codeBreakerResult,
      resultSummary: (copy, run) =>
          copy.codeBreakerUsed(run.guesses.length, run.puzzle.tier.attempts),
      tierDescription: (index) {
        final tier = CodeBreakerTier.values[index];
        return copy.codeBreakerScope(tier.length, tier.alphabet, tier.attempts);
      },
      practice: () => CodeBreakerRun(const CodeBreakerDeck.practice()),
      buildBoard: _board,
      showRoundProgress: false,
      actions: (
        active: store.activeCodeBreaker,
        latest: store.latestCodeBreaker,
        start: (seed, tier) => store.startCodeBreaker(
          seed: seed,
          tier: CodeBreakerTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveCodeBreaker(session, action, activeMs: elapsed),
        saveTime: store.saveCodeBreakerTime,
        discard: store.discardCodeBreaker,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  CodeBreakerRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final theme = Theme.of(context);
  final tier = run.puzzle.tier;
  final remaining = tier.attempts - run.guesses.length;
  final draft = run.draft;
  final draftFull = draft.length == tier.length;
  return [
    if (run.reviewing) ...[
      ChoiceHeading(
        run.solved ? copy.codeBreakerSolved : copy.codeBreakerFailed,
      ),
      const SizedBox(height: 8),
      Text(copy.codeBreakerRevealed(_codeText(run.puzzle.secret))),
      const SizedBox(height: 10),
      Text(copy.codeBreakerUsed(run.guesses.length, tier.attempts)),
    ] else ...[
      ChoiceHeading(copy.codeBreakerPrompt),
      const SizedBox(height: 8),
      Text(copy.codeBreakerRemaining(remaining)),
      const SizedBox(height: 6),
      Text(tier.repeats ? copy.codeBreakerRepeats : copy.codeBreakerUnique),
      const SizedBox(height: 10),
      _Draft(code: draft, length: tier.length),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          for (var index = 0; index < tier.alphabet; index++)
            _SymbolButton(index: index, run: run, action: act),
        ],
      ),
      if (draftFull && !run.canApply(CodeBreakerRun.submitAction)) ...[
        const SizedBox(height: 8),
        Text(copy.codeBreakerDuplicate),
      ],
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        runSpacing: 6,
        children: [
          FilledButton(
            onPressed: act != null && run.canApply(CodeBreakerRun.submitAction)
                ? () => act(CodeBreakerRun.submitAction)
                : null,
            child: Text(copy.codeBreakerSubmit),
          ),
          OutlinedButton(
            onPressed: act != null && run.canApply(CodeBreakerRun.undoAction)
                ? () => act(CodeBreakerRun.undoAction)
                : null,
            child: Text(copy.codeBreakerUndo),
          ),
        ],
      ),
    ],
    const SizedBox(height: 16),
    Text(copy.codeBreakerClues, style: theme.textTheme.titleMedium),
    const SizedBox(height: 5),
    Text(copy.codeBreakerHint),
    const SizedBox(height: 8),
    for (final (index, clue) in run.puzzle.clues.indexed)
      _ClueRow(clue: clue, label: copy.codeBreakerOpening(index + 1)),
    if (run.guesses.isNotEmpty) ...[
      const SizedBox(height: 10),
      Text(copy.codeBreakerHistory, style: theme.textTheme.titleMedium),
      const SizedBox(height: 6),
      for (final (index, guess) in run.guesses.indexed)
        _ClueRow(clue: guess, label: copy.codeBreakerGuess(index + 1)),
    ],
  ];
}

class _Draft extends StatelessWidget {
  const _Draft({required this.code, required this.length});

  final String code;
  final int length;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      label: code.isEmpty
          ? copy.codeBreakerEmptyDraft
          : copy.codeBreakerDraft(_codeText(code)),
      excludeSemantics: true,
      child: Wrap(
        spacing: 7,
        runSpacing: 6,
        children: [
          for (var slot = 0; slot < length; slot++)
            Container(
              width: 47,
              height: 51,
              alignment: Alignment.center,
              // Filled slots are glossy beads that pop in; empty ones are
              // sunken sockets.
              decoration: BoxDecoration(
                gradient: slot < code.length
                    ? RadialGradient(
                        center: const Alignment(-.35, -.45),
                        colors: [
                          Color.lerp(colors.primary, Colors.white, .55)!,
                          colors.primary,
                        ],
                      )
                    : null,
                color: slot < code.length ? null : colors.surfaceContainerLow,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: slot < code.length
                      ? Color.lerp(colors.primary, Colors.black, .2)!
                      : colors.outlineVariant,
                  width: 1.5,
                ),
                boxShadow: slot < code.length
                    ? [
                        BoxShadow(
                          color: colors.primary.withValues(alpha: .35),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: slot < code.length
                  ? PopIn(
                      key: ValueKey((slot, code[slot])),
                      child: Text(
                        code[slot].toUpperCase(),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: colors.onPrimary,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    )
                  : Icon(
                      Icons.horizontal_rule_rounded,
                      color: colors.onSurfaceVariant,
                    ),
            ),
        ],
      ),
    );
  }
}

class _SymbolButton extends StatelessWidget {
  const _SymbolButton({
    required this.index,
    required this.run,
    required this.action,
  });

  final int index;
  final CodeBreakerRun run;
  final ValueChanged<String>? action;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final symbol = String.fromCharCode(97 + index);
    return OutlinedButton(
      onPressed: action != null && run.canApply(symbol)
          ? () => action!(symbol)
          : null,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12),
      ),
      child: Semantics(
        label: copy.codeBreakerAdd(symbol.toUpperCase()),
        excludeSemantics: true,
        child: Text(symbol.toUpperCase()),
      ),
    );
  }
}

class _ClueRow extends StatelessWidget {
  const _ClueRow({required this.clue, required this.label});

  final CodeClue clue;
  final String label;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              container: true,
              header: true,
              label: copy.codeBreakerClueCode(label, _codeText(clue.code)),
              excludeSemantics: true,
              child: Text(
                '$label · ${_codeText(clue.code)}',
                style: theme.textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 16,
              runSpacing: 5,
              children: [
                Text(copy.codeBreakerExact(clue.feedback.exact)),
                Text(copy.codeBreakerMisplaced(clue.feedback.misplaced)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

String _codeText(String code) => code.toUpperCase().split('').join(' ');
