import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/design/motion.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'word_builder_rules.dart';
import 'word_guess_rules.dart';
import 'word_guess_session.dart';
import 'language_choice.dart';

class WordGuessScreen extends StatelessWidget {
  const WordGuessScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final WordGuessStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final language = languageForLocale(
      Localizations.localeOf(context),
      WordBoard.languages,
    );
    return ChoiceTrainingScreen<
      WordGuessRun,
      WordGuessSession,
      WordGuessConflict
    >(
      initialSeed: initialSeed,
      title: copy.wordGuessTitle,
      introduction: copy.wordGuessIntro,
      resultTitle: copy.wordGuessResult,
      resultSummary: (copy, run) => copy.wordGuessResultSummary(
        run.results.whereType<int>().length,
        run.roundCount,
      ),
      tierDescription: (index) {
        final tier = WordGuessTier.values[index];
        return copy.wordGuessScope(
          tier.rounds,
          tier.length(language),
          tier.guesses,
        );
      },
      practice: () => WordGuessRun(WordGuessDeck.practice(language), 6),
      buildBoard: _board,
      actions: (
        active: store.activeWordGuess,
        latest: store.latestWordGuess,
        start: (seed, tier) => store.startWordGuess(
          seed: seed,
          tier: WordGuessTier.values[tier],
          language: language,
        ),
        save: (session, action, elapsed) =>
            store.saveWordGuess(session, action, activeMs: elapsed),
        saveTime: store.saveWordGuessTime,
        discard: store.discardWordGuess,
      ),
    );
  }
}

const _green = Color(0xff15803d);
const _amber = Color(0xfffacc15);

List<Widget> _board(
  BuildContext context,
  WordGuessRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final input = run.reviewing ? null : act;
  final rows = run.rows;
  return [
    ChoiceHeading(
      copy.wordGuessGuesses(
        math.min(rows.length + (run.reviewing ? 0 : 1), run.guesses),
        run.guesses,
      ),
    ),
    const SizedBox(height: 8),
    Semantics(
      liveRegion: true,
      child: Text(
        run.reviewing
            ? (run.solved
                  ? copy.wordGuessSolved(rows.length)
                  : copy.wordGuessMissed(run.answer.toUpperCase()))
            : run.typing.isEmpty
            ? copy.wordGuessEmpty
            : copy.wordGuessTyping(run.typing.join().toUpperCase()),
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
            ? WordGuessRun.deleteAction
            : key == LogicalKeyboardKey.enter ||
                  key == LogicalKeyboardKey.numpadEnter
            ? WordGuessRun.submitAction
            : event.character?.toLowerCase();
        if (action == null || !run.canApply(action)) {
          return KeyEventResult.ignored;
        }
        input(action);
        return KeyEventResult.handled;
      },
      child: Column(
        children: [
          for (var r = 0; r < run.guesses; r++)
            _GuessRow(
              key: ValueKey('${run.round}-$r'),
              number: r + 1,
              letters: r < rows.length
                  ? rows[r]
                  : r == rows.length && !run.reviewing
                  ? run.typing
                  : const [],
              length: run.deck.length,
              marks: r < rows.length
                  ? markGuess(rows[r], run.answerLetters)
                  : null,
              celebrate: run.solved && r == rows.length - 1,
            ),
        ],
      ),
    ),
    const SizedBox(height: 16),
    if (!run.reviewing) _Keyboard(run: run, act: input),
    if (run.complete) ...[
      // A spoiler-free grid of colours to share, like the daily word games.
      OutlinedButton.icon(
        onPressed: () => SharePlus.instance.share(
          ShareParams(text: wordGuessShareText(copy, run)),
        ),
        icon: const Icon(Icons.ios_share_rounded),
        label: Text(copy.wordGuessShare),
      ),
    ],
  ];
}

/// Coloured squares for each guess of the last word, without letters.
String wordGuessShareText(AppLocalizations copy, WordGuessRun run) {
  final rows = [
    for (final row in run.rows)
      markGuess(row, run.answerLetters)
          .map(
            (m) => switch (m) {
              LetterMark.correct => '\u{1F7E9}',
              LetterMark.present => '\u{1F7E8}',
              LetterMark.absent => '\u{2B1C}',
            },
          )
          .join(),
  ];
  final score = run.solved
      ? '${run.rows.length}/${run.guesses}'
      : 'X/${run.guesses}';
  return '${copy.wordGuessTitle} $score\n${rows.join('\n')}';
}

class _GuessRow extends StatelessWidget {
  const _GuessRow({
    super.key,
    required this.number,
    required this.letters,
    required this.length,
    required this.marks,
    required this.celebrate,
  });

  final int number;
  final List<String> letters;
  final int length;
  final List<LetterMark>? marks;
  final bool celebrate;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final marks = this.marks;
    final label = marks == null
        ? null
        : copy.wordGuessRow(
            number,
            [
              for (var i = 0; i < letters.length; i++)
                switch (marks[i]) {
                  LetterMark.correct => copy.wordGuessCorrectLetter(
                    letters[i].toUpperCase(),
                  ),
                  LetterMark.present => copy.wordGuessPresentLetter(
                    letters[i].toUpperCase(),
                  ),
                  LetterMark.absent => copy.wordGuessAbsentLetter(
                    letters[i].toUpperCase(),
                  ),
                },
            ].join(', '),
          );
    return Semantics(
      label: label,
      excludeSemantics: label != null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < length; i++)
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: _Tile(
                    letter: i < letters.length ? letters[i] : '',
                    mark: marks?[i],
                    column: i,
                    celebrate: celebrate,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// One letter. A checked letter flips over to its colour, a little after
/// the letter before it; a solved row then hops in a wave.
class _Tile extends StatelessWidget {
  const _Tile({
    required this.letter,
    required this.mark,
    required this.column,
    required this.celebrate,
  });

  final String letter;
  final LetterMark? mark;
  final int column;
  final bool celebrate;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget face(LetterMark? shown) {
      final (fill, ink) = switch (shown) {
        LetterMark.correct => (_green, Colors.white),
        LetterMark.present => (_amber, const Color(0xff1f2937)),
        LetterMark.absent => (scheme.outline, scheme.surface),
        null => (scheme.surfaceContainerHigh, scheme.onSurface),
      };
      return AspectRatio(
        aspectRatio: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 58),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: letter.isEmpty || shown != null
                    ? scheme.outlineVariant
                    : scheme.primary,
                width: 2,
              ),
            ),
            child: Center(
              child: FittedBox(
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Text(
                    letter.toUpperCase(),
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final mark = this.mark;
    if (mark == null || Motion.still(context)) return face(mark);
    final delay = column * 120;
    const flip = 360;
    final hop = celebrate ? 300 : 0;
    final total = delay + flip + (celebrate ? 200 + hop : 0);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: total),
      builder: (context, t, _) {
        final ms = t * total;
        final f = ((ms - delay) / flip).clamp(0.0, 1.0);
        final angle = f * math.pi;
        final shown = f < .5 ? null : mark;
        final h = celebrate
            ? ((ms - delay - flip - 200 + column * 60) / hop).clamp(0.0, 1.0)
            : 0.0;
        return Transform.translate(
          offset: Offset(0, -10 * math.sin(h * math.pi)),
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, .002)
              ..rotateX(f < .5 ? angle : angle - math.pi),
            child: face(shown),
          ),
        );
      },
    );
  }
}

class _Keyboard extends StatelessWidget {
  const _Keyboard({required this.run, required this.act});

  final WordGuessRun run;
  final ValueChanged<String>? act;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final marks = run.keyMarks;
    final act = this.act;
    Widget key(
      String label,
      String action,
      String semantics, {
      Color? fill,
      Color? ink,
    }) => Semantics(
      button: true,
      label: semantics,
      excludeSemantics: true,
      enabled: act != null && run.canApply(action),
      onTap: act != null && run.canApply(action) ? () => act(action) : null,
      child: Material(
        color: fill ?? scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: act != null && run.canApply(action) ? () => act(action) : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 34, minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: ink ?? scheme.onSurface,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 4,
      runSpacing: 4,
      children: [
        for (final letter in run.deck.keyboard)
          switch (marks[letter]) {
            LetterMark.correct => key(
              letter.toUpperCase(),
              letter,
              copy.wordGuessKey(letter.toUpperCase()),
              fill: _green,
              ink: Colors.white,
            ),
            LetterMark.present => key(
              letter.toUpperCase(),
              letter,
              copy.wordGuessKey(letter.toUpperCase()),
              fill: _amber,
              ink: const Color(0xff1f2937),
            ),
            LetterMark.absent => key(
              letter.toUpperCase(),
              letter,
              copy.wordGuessKey(letter.toUpperCase()),
              fill: scheme.outline,
              ink: scheme.surface,
            ),
            null => key(
              letter.toUpperCase(),
              letter,
              copy.wordGuessKey(letter.toUpperCase()),
            ),
          },
        key(
          copy.wordGuessDelete,
          WordGuessRun.deleteAction,
          copy.wordGuessDelete,
        ),
        key(
          copy.wordGuessEnter,
          WordGuessRun.submitAction,
          copy.wordGuessEnter,
          fill: scheme.primary,
          ink: scheme.onPrimary,
        ),
      ],
    );
  }
}
