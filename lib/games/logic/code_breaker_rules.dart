import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum CodeBreakerTier {
  starter(3, 4, 5, false),
  standard(4, 6, 8, false),
  advanced(5, 6, 10, true);

  const CodeBreakerTier(
    this.length,
    this.alphabet,
    this.attempts,
    this.repeats,
  );

  final int length;
  final int alphabet;
  final int attempts;
  final bool repeats;
}

typedef CodeFeedback = ({int exact, int misplaced});
typedef CodeClue = ({String code, CodeFeedback feedback});

final class CodeBreakerPuzzle {
  const CodeBreakerPuzzle._(this.tier, this.secret, this.clues);

  final CodeBreakerTier tier;
  final String secret;
  final List<CodeClue> clues;

  static CodeFeedback compare(String guess, String secret) {
    if (secret.length != guess.length || guess.isEmpty || guess.length > 5) {
      throw ArgumentError('Codes must have the same length from 1 to 5.');
    }
    var exact = 0;
    var left = 0;
    var right = 0;
    for (var index = 0; index < guess.length; index++) {
      final guessSymbol = guess.codeUnitAt(index) - 97;
      final secretSymbol = secret.codeUnitAt(index) - 97;
      if (guessSymbol < 0 ||
          guessSymbol >= 6 ||
          secretSymbol < 0 ||
          secretSymbol >= 6) {
        throw ArgumentError('Codes must use letters a through f.');
      }
      if (guessSymbol == secretSymbol) {
        exact++;
      } else {
        left += 1 << (guessSymbol * 3);
        right += 1 << (secretSymbol * 3);
      }
    }
    var misplaced = 0;
    for (var index = 0; index < 6; index++) {
      final a = left & 7;
      final b = right & 7;
      misplaced += a < b ? a : b;
      left >>= 3;
      right >>= 3;
    }
    return (exact: exact, misplaced: misplaced);
  }

  static List<String> legalCodes(CodeBreakerTier tier) => _catalogue[tier]!;

  static final _catalogue = {
    for (final tier in CodeBreakerTier.values) tier: _codes(tier),
  };

  static List<String> _codes(CodeBreakerTier tier) {
    final result = <String>[];
    void extend(String previous) {
      if (previous.length == tier.length) {
        result.add(previous);
        return;
      }
      for (var symbol = 0; symbol < tier.alphabet; symbol++) {
        final letter = String.fromCharCode(97 + symbol);
        if (tier.repeats || !previous.contains(letter)) {
          extend(previous + letter);
        }
      }
    }

    extend('');
    return List.unmodifiable(result);
  }
}

final class CodeBreakerDeck {
  CodeBreakerDeck({required int seed, required CodeBreakerTier tier})
    : puzzle = _generate(seed, tier);

  const CodeBreakerDeck.practice()
    : puzzle = const CodeBreakerPuzzle._(CodeBreakerTier.starter, 'bac', [
        (code: 'bad', feedback: (exact: 2, misplaced: 0)),
      ]);

  static const gameId = 'LOG08';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final CodeBreakerPuzzle puzzle;

  static CodeBreakerPuzzle _generate(int seed, CodeBreakerTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final codes = CodeBreakerPuzzle.legalCodes(tier);
    final secret = codes[random.next(codes.length)];
    var remaining = codes;
    final clues = <CodeClue>[];
    for (var step = 0; step < 3; step++) {
      CodeClue? best;
      List<String>? bestGroup;
      for (var attempt = 0; attempt < 10; attempt++) {
        final probe = codes[random.next(codes.length)];
        if (probe == secret || clues.any((clue) => clue.code == probe)) {
          continue;
        }
        final feedback = CodeBreakerPuzzle.compare(probe, secret);
        final group = remaining
            .where((code) => CodeBreakerPuzzle.compare(probe, code) == feedback)
            .toList();
        if (group.length < 2 || group.length == remaining.length) continue;
        final distance = (group.length - tier.attempts).abs();
        if (bestGroup == null ||
            distance < (bestGroup.length - tier.attempts).abs()) {
          best = (code: probe, feedback: feedback);
          bestGroup = group;
        }
        if (distance == 0) break;
      }
      if (best == null || bestGroup == null) break;
      clues.add(best);
      remaining = bestGroup;
      if (remaining.length <= tier.attempts) {
        return CodeBreakerPuzzle._(tier, secret, List.unmodifiable(clues));
      }
    }
    return _guaranteed(random, tier, secret);
  }

  static CodeBreakerPuzzle _guaranteed(
    SeededRandom random,
    CodeBreakerTier tier,
    String secret,
  ) {
    final slot = random.next(tier.length);
    final alternatives =
        [
              for (var symbol = 0; symbol < tier.alphabet; symbol++)
                String.fromCharCode(97 + symbol),
            ]
            .where(
              (letter) =>
                  !secret.contains(letter) ||
                  (tier.repeats && secret[slot] != letter),
            )
            .toList();
    random.shuffle(alternatives);
    CodeClue clue(String symbol) {
      final probe = secret.replaceRange(slot, slot + 1, symbol);
      return (code: probe, feedback: CodeBreakerPuzzle.compare(probe, secret));
    }

    // Each first-clue candidate differs from its probe in one slot. For
    // Advanced, a second replacement forces that slot to be the changed one.
    return CodeBreakerPuzzle._(
      tier,
      secret,
      List.unmodifiable([
        clue(alternatives.first),
        if (tier.repeats) clue(alternatives[1]),
      ]),
    );
  }
}

final class CodeBreakerRun implements RoundRun {
  CodeBreakerRun(this.deck);

  static const scoreVersion = 1;
  static const undoAction = '?';
  static const submitAction = '!';

  final CodeBreakerDeck deck;
  final _guesses = <CodeClue>[];
  String _draft = '';

  CodeBreakerPuzzle get puzzle => deck.puzzle;
  String get draft => _draft;
  List<CodeClue> get guesses => List.unmodifiable(_guesses);
  bool get solved =>
      _guesses.isNotEmpty && _guesses.last.feedback.exact == puzzle.tier.length;

  @override
  int get round => 0;
  @override
  int get roundCount => 1;
  @override
  bool get reviewing => complete;
  @override
  bool get complete => solved || _guesses.length == puzzle.tier.attempts;
  @override
  bool get correct => solved;
  @override
  int get points => solved
      ? 100 - (60 * (_guesses.length - 1) / (puzzle.tier.attempts - 1)).round()
      : 0;

  @override
  bool canApply(String action) {
    if (complete) return false;
    switch (action) {
      case submitAction:
        return _draft.length == puzzle.tier.length &&
            !_guesses.any((guess) => guess.code == _draft) &&
            !puzzle.clues.any((clue) => clue.code == _draft);
      case undoAction:
        return _draft.isNotEmpty;
      default:
        if (action.length != 1 || _draft.length == puzzle.tier.length) {
          return false;
        }
        final symbol = action.codeUnitAt(0) - 97;
        return symbol >= 0 &&
            symbol < puzzle.tier.alphabet &&
            (puzzle.tier.repeats || !_draft.contains(action));
    }
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case submitAction:
        _guesses.add((
          code: _draft,
          feedback: CodeBreakerPuzzle.compare(_draft, puzzle.secret),
        ));
        _draft = '';
      case undoAction:
        _draft = _draft.substring(0, _draft.length - 1);
      default:
        _draft += action;
    }
    return true;
  }
}
