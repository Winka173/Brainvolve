import 'package:flutter/material.dart';

import '../framework/candy_mark.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/timed_exposure.dart';
import 'symbol_recall_art.dart';
import 'symbol_recall_rules.dart';
import 'symbol_recall_session.dart';

class SymbolRecallScreen extends StatelessWidget {
  const SymbolRecallScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final SymbolRecallStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      SymbolRecallRun,
      SymbolRecallSession,
      SymbolRecallConflict
    >(
      initialSeed: initialSeed,
      title: copy.symbolRecallTitle,
      introduction: copy.symbolRecallIntro,
      resultTitle: copy.symbolRecallResult,
      resultSummary: (copy, run) =>
          copy.symbolRecallGrade(run.hits, run.opportunities),
      tierDescription: (index) {
        final tier = SymbolRecallTier.values[index];
        return copy.symbolRecallScope(
          tier.rounds,
          tier.studyCount,
          tier.trayCount,
        );
      },
      practice: () => SymbolRecallRun(SymbolRecallDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeSymbolRecall,
        latest: store.latestSymbolRecall,
        start: (seed, tier) => store.startSymbolRecall(
          seed: seed,
          tier: SymbolRecallTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveSymbolRecall(session, action, activeMs: elapsed),
        saveTime: store.saveSymbolRecallTime,
        discard: store.discardSymbolRecall,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  SymbolRecallRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final hide = act == null ? null : () => act(SymbolRecallRun.hideAction);
  return switch (run.phase) {
    SymbolRecallPhase.study => [
      TimedExposure(
        key: ValueKey(run.round),
        duration: run.deck.exposure,
        hide: hide,
        visible: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ChoiceHeading(copy.symbolRecallStudy),
            const SizedBox(height: 8),
            Text(copy.symbolRecallStudyHint),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final glyph in run.puzzle.study) _GlyphTile(glyph: glyph),
              ],
            ),
          ],
        ),
        concealed: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ChoiceHeading(copy.symbolRecallHidden),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: hide,
              child: Text(copy.symbolRecallContinue),
            ),
          ],
        ),
      ),
    ],
    SymbolRecallPhase.recall => [
      ChoiceHeading(
        run.allAnswered ? copy.symbolRecallAll : copy.symbolRecallPrompt,
      ),
      const SizedBox(height: 8),
      Text(
        copy.symbolRecallProgress(run.answers.length, run.puzzle.tray.length),
      ),
      const SizedBox(height: 13),
      if (run.allAnswered)
        FilledButton(
          onPressed: act == null
              ? null
              : () => act(SymbolRecallRun.gradeAction),
          child: Text(copy.symbolRecallCheck),
        )
      else ...[
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: _GlyphTile(glyph: run.current, size: 96, live: true),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.tonal(
              onPressed: act == null ? null : () => act('y'),
              child: Text(copy.symbolRecallSeen),
            ),
            OutlinedButton(
              onPressed: act == null ? null : () => act('n'),
              child: Text(copy.symbolRecallNew),
            ),
          ],
        ),
      ],
      if (run.answers.isNotEmpty) ...[
        const SizedBox(height: 6),
        TextButton(
          onPressed: act == null ? null : () => act(SymbolRecallRun.undoAction),
          child: Text(copy.symbolRecallUndo),
        ),
      ],
    ],
    SymbolRecallPhase.review => [
      ChoiceHeading(
        copy.symbolRecallGrade(run.roundHits, run.puzzle.tray.length),
      ),
      const SizedBox(height: 14),
      for (final (index, glyph) in run.puzzle.tray.indexed)
        _ReviewRow(
          glyph: glyph,
          seen: run.puzzle.target.contains(glyph),
          choice: run.answers[index],
        ),
    ],
  };
}

String _describe(AppLocalizations copy, RecallGlyph glyph) =>
    copy.symbolRecallDescribe(
      copy.symbolRecallShape(glyph.shape.name),
      copy.symbolRecallDetail(glyph.detail.name),
    );

class _GlyphTile extends StatelessWidget {
  const _GlyphTile({required this.glyph, this.size = 60, this.live = false});

  final RecallGlyph glyph;
  final double size;
  final bool live;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final copy = AppLocalizations.of(context);
    return Semantics(
      container: true,
      liveRegion: live,
      label: _describe(copy, glyph),
      excludeSemantics: true,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.primaryContainer,
          border: Border.all(color: colors.outlineVariant),
          borderRadius: BorderRadius.circular(12),
        ),
        child: RecallGlyphArt(glyph, size: size * .72),
      ),
    );
  }
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({
    required this.glyph,
    required this.seen,
    required this.choice,
  });

  final RecallGlyph glyph;
  final bool seen;
  final bool choice;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          _GlyphTile(glyph: glyph, size: 48),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              copy.symbolRecallReview(
                choice == seen ? 'correct' : 'incorrect',
                seen ? copy.symbolRecallSeen : copy.symbolRecallNew,
              ),
            ),
          ),
          Icon(
            seen == choice ? CandyIcons.check : CandyIcons.cross,
            color: seen == choice ? colors.primary : colors.error,
          ),
        ],
      ),
    );
  }
}
