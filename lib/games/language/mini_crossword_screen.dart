import 'package:flutter/material.dart';
import '../framework/candy_mark.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'mini_crossword_rules.dart';
import 'mini_crossword_session.dart';
import 'language_choice.dart';

class MiniCrosswordScreen extends StatelessWidget {
  const MiniCrosswordScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final MiniCrosswordStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final language = languageForLocale(
      Localizations.localeOf(context),
      MiniCrosswordDeck.languages,
    );
    return ChoiceTrainingScreen<
      MiniCrosswordRun,
      MiniCrosswordSession,
      MiniCrosswordConflict
    >(
      initialSeed: initialSeed,
      title: copy.miniCrosswordTitle,
      introduction: copy.miniCrosswordIntro,
      resultTitle: copy.miniCrosswordResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.wordsRight, run.totalWords),
      tierDescription: (index) {
        final tier = MiniCrosswordTier.values[index];
        return copy.miniCrosswordScope(tier.rounds, tier.words);
      },
      practice: () => MiniCrosswordRun(MiniCrosswordDeck.practice(language)),
      buildBoard: _board,
      actions: (
        active: store.activeMiniCrossword,
        latest: store.latestMiniCrossword,
        start: (seed, tier) => store.startMiniCrossword(
          seed: seed,
          tier: MiniCrosswordTier.values[tier],
          language: language,
        ),
        save: (session, action, elapsed) =>
            store.saveMiniCrossword(session, action, activeMs: elapsed),
        saveTime: store.saveMiniCrosswordTime,
        discard: store.discardMiniCrossword,
      ),
    );
  }
}

String _clueText(AppLocalizations copy, CrosswordClue clue) =>
    switch (clue.kind) {
      ClueKind.same => copy.miniCrosswordSame(clue.hint),
      ClueKind.opposite => copy.miniCrosswordOpposite(clue.hint),
    };

List<Widget> _board(
  BuildContext context,
  MiniCrosswordRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final scheme = Theme.of(context).colorScheme;
  final puzzle = run.puzzle;
  final input = run.reviewing ? null : act;
  final active = run.entry.cells.toSet();
  final numbers = <(int, int), int>{
    for (final (i, e) in puzzle.entries.indexed) (e.row, e.col): i + 1,
  };
  void send(String a) {
    if (input != null && run.canApply(a)) input(a);
  }

  return [
    Text(
      copy.languageContentReview,
      style: Theme.of(context).textTheme.bodySmall,
    ),
    const SizedBox(height: 8),
    Semantics(
      liveRegion: true,
      child: ChoiceHeading(
        run.reviewing
            ? (run.correct
                  ? copy.miniCrosswordSolved
                  : copy.miniCrosswordChecked)
            : copy.miniCrosswordClue(
                run.selected + 1,
                run.entry.letters.length,
                _clueText(copy, run.entry.clue),
              ),
      ),
    ),
    const SizedBox(height: 12),
    Focus(
      autofocus: true,
      includeSemantics: false,
      onKeyEvent: (node, event) {
        if (input == null || event is! KeyDownEvent) {
          return KeyEventResult.ignored;
        }
        final key = event.logicalKey;
        final action = key == LogicalKeyboardKey.backspace
            ? MiniCrosswordRun.deleteAction
            : key == LogicalKeyboardKey.enter
            ? MiniCrosswordRun.checkAction
            : event.character?.toLowerCase();
        if (action == null || !run.canApply(action)) {
          return KeyEventResult.ignored;
        }
        input(action);
        return KeyEventResult.handled;
      },
      child: Semantics(
        container: true,
        label: copy.miniCrosswordGrid(puzzle.rows, puzzle.cols),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = (constraints.maxWidth / puzzle.cols).clamp(0.0, 46.0);
            return Center(
              child: Column(
                children: [
                  for (var r = 0; r < puzzle.rows; r++)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var c = 0; c < puzzle.cols; c++)
                          SizedBox.square(
                            dimension: size,
                            child: puzzle.solution.containsKey((r, c))
                                ? _Cell(
                                    letter: run.reviewing
                                        ? puzzle.solution[(r, c)]!
                                        : run.fills[(r, c)] ?? '',
                                    number: numbers[(r, c)],
                                    active: active.contains((r, c)),
                                    wrong:
                                        run.reviewing &&
                                        run.fills[(r, c)] !=
                                            puzzle.solution[(r, c)],
                                    reviewing: run.reviewing,
                                  )
                                : null,
                          ),
                      ],
                    ),
                ],
              ),
            );
          },
        ),
      ),
    ),
    const SizedBox(height: 12),
    for (final (i, e) in puzzle.entries.indexed)
      Padding(
        padding: const EdgeInsets.only(bottom: 4),
        child: Semantics(
          selected: i == run.selected,
          child: ListTile(
            dense: true,
            selected: i == run.selected,
            selectedTileColor: scheme.primaryContainer,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            leading: Text('${i + 1}'),
            title: Text('${_clueText(copy, e.clue)} (${e.letters.length})'),
            subtitle: Text(
              e.across ? copy.miniCrosswordAcross : copy.miniCrosswordDown,
            ),
            trailing: run.reviewing
                ? Icon(
                    run.entryRight(e) ? CandyIcons.check : CandyIcons.cross,
                    color: run.entryRight(e)
                        ? const Color(0xff15803d)
                        : scheme.error,
                  )
                : null,
            onTap: input != null && run.canApply('$i')
                ? () => send('$i')
                : null,
          ),
        ),
      ),
    if (!run.reviewing) ...[
      const SizedBox(height: 8),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 4,
        runSpacing: 4,
        children: [
          for (final l in run.keyboard)
            Semantics(
              button: true,
              label: copy.wordGuessKey(l.toUpperCase()),
              excludeSemantics: true,
              onTap: run.canApply(l) && input != null ? () => send(l) : null,
              child: SizedBox(
                width: 40,
                height: 44,
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: run.canApply(l) && input != null
                      ? () => send(l)
                      : null,
                  child: Text(l.toUpperCase()),
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 8),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        children: [
          OutlinedButton(
            onPressed:
                input != null && run.canApply(MiniCrosswordRun.deleteAction)
                ? () => send(MiniCrosswordRun.deleteAction)
                : null,
            child: Text(copy.wordGuessDelete),
          ),
          FilledButton(
            onPressed:
                input != null && run.canApply(MiniCrosswordRun.checkAction)
                ? () => send(MiniCrosswordRun.checkAction)
                : null,
            child: Text(copy.miniCrosswordCheck),
          ),
        ],
      ),
    ],
  ];
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.letter,
    required this.number,
    required this.active,
    required this.wrong,
    required this.reviewing,
  });

  final String letter;
  final int? number;
  final bool active;
  final bool wrong;
  final bool reviewing;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(1.5),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          color: reviewing
              ? (wrong ? scheme.errorContainer : const Color(0xffdcfce7))
              : active
              ? scheme.primaryContainer
              : scheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: scheme.outline),
        ),
        child: Stack(
          children: [
            if (number != null)
              Positioned(
                left: 3,
                top: 1,
                child: Text('$number', style: const TextStyle(fontSize: 9)),
              ),
            Center(
              child: FittedBox(
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Text(
                    letter.toUpperCase(),
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                      color: reviewing
                          ? const Color(0xff1f2937)
                          : scheme.onSurface,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
