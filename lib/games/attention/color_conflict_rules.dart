import '../framework/seeded_random.dart';

enum ColorInk { red, blue, green, violet }

enum ColorConflictRule { ink, word }

enum ColorConflictTier {
  starter(rounds: 12, conflictsPerRule: 3, paletteSize: 3, deadlineMs: 5500),
  standard(rounds: 20, conflictsPerRule: 7, paletteSize: 4, deadlineMs: 3900),
  advanced(rounds: 24, conflictsPerRule: 9, paletteSize: 4, deadlineMs: 2900);

  const ColorConflictTier({
    required this.rounds,
    required this.conflictsPerRule,
    required this.paletteSize,
    required this.deadlineMs,
  });

  final int rounds;
  final int conflictsPerRule;
  final int paletteSize;
  final int deadlineMs;

  Duration get deadline => Duration(milliseconds: deadlineMs);
}

typedef ColorPrompt = ({ColorConflictRule rule, ColorInk word, ColorInk ink});

extension ColorPromptAnswer on ColorPrompt {
  ColorInk get correct => rule == ColorConflictRule.ink ? ink : word;
}

final class ColorConflictDeck {
  ColorConflictDeck._(
    this.seed,
    this.tier,
    this.palette,
    List<ColorPrompt> prompts,
  ) : prompts = List.unmodifiable(prompts);

  static const gameId = 'ATT02';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  factory ColorConflictDeck.generate({
    required int seed,
    required ColorConflictTier tier,
  }) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final palette = List<ColorInk>.unmodifiable(
      ColorInk.values.take(tier.paletteSize),
    );
    final perRule = tier.rounds ~/ 2;
    List<ColorPrompt> build(ColorConflictRule rule) {
      final conflicts = [
        for (var i = 0; i < perRule; i++) i < tier.conflictsPerRule,
      ];
      random.shuffle(conflicts);
      final answers = <ColorInk>[];
      while (answers.length < perRule) {
        final bag = palette.toList();
        random.shuffle(bag);
        answers.addAll(bag);
      }
      return [
        for (var i = 0; i < perRule; i++)
          _prompt(rule, answers[i], conflicts[i], palette, random),
      ];
    }

    final ink = build(ColorConflictRule.ink);
    final word = build(ColorConflictRule.word);
    final prompts = <ColorPrompt>[];
    for (var i = 0; i < perRule; i++) {
      prompts.addAll(
        random.next(2) == 0 ? [ink[i], word[i]] : [word[i], ink[i]],
      );
    }
    return ColorConflictDeck._(seed, tier, palette, prompts);
  }

  static ColorPrompt _prompt(
    ColorConflictRule rule,
    ColorInk correct,
    bool conflict,
    List<ColorInk> palette,
    SeededRandom random,
  ) {
    var distractor = correct;
    if (conflict) {
      final alternatives = palette.where((ink) => ink != correct).toList();
      distractor = alternatives[random.next(alternatives.length)];
    }
    return rule == ColorConflictRule.ink
        ? (rule: rule, ink: correct, word: distractor)
        : (rule: rule, word: correct, ink: distractor);
  }

  final int seed;
  final ColorConflictTier tier;
  final List<ColorInk> palette;
  final List<ColorPrompt> prompts;
}

typedef ColorRoundResult = ({
  ColorInk? response,
  bool correct,
  bool timedOut,
  Duration? correctResponseTime,
});

final class ColorConflictRun {
  ColorConflictRun(this.deck, {required this.timed});

  static const scoreVersion = 1;

  final ColorConflictDeck deck;
  final bool timed;
  final _results = <ColorRoundResult>[];

  int get answered => _results.length;
  ColorRoundResult? get lastResult => _results.lastOrNull;
  bool get complete => answered == deck.prompts.length;
  ColorPrompt get prompt => deck.prompts[answered];

  /// Whether each answered card was right, oldest first.
  List<bool> get marks => [for (final result in _results) result.correct];
  int get correct => _results.where((result) => result.correct).length;
  int get points => (100 * correct / deck.prompts.length).round();
  int get timeouts => _results.where((result) => result.timedOut).length;

  Duration? get medianCorrect {
    final samples =
        _results.map((result) => result.correctResponseTime).nonNulls.toList()
          ..sort();
    if (samples.isEmpty) return null;
    final middle = samples.length ~/ 2;
    if (samples.length.isOdd) return samples[middle];
    return Duration(
      microseconds:
          (samples[middle - 1].inMicroseconds +
              samples[middle].inMicroseconds) ~/
          2,
    );
  }

  ColorRoundResult submit(
    ColorInk? response, {
    Duration? elapsed,
    bool timingEligible = true,
  }) {
    if (complete) throw StateError('This run is complete.');
    final timeout = elapsed != null && elapsed >= deck.tier.deadline;
    if ((elapsed != null) != timed ||
        (elapsed?.isNegative ?? false) ||
        (response == null && !timeout) ||
        (response != null && !deck.palette.contains(response))) {
      throw ArgumentError('Invalid Color Conflict response or timing.');
    }
    final correct = !timeout && response == prompt.correct;
    final result = (
      response: timeout ? null : response,
      correct: correct,
      timedOut: timeout,
      correctResponseTime: correct && timingEligible ? elapsed : null,
    );
    _results.add(result);
    return result;
  }
}

final class ColorConflictClock {
  ColorConflictClock(this._now);

  final Duration Function() _now;
  Duration _accumulated = Duration.zero;
  Duration? _start;

  Duration get elapsed {
    final start = _start;
    return start == null ? _accumulated : _accumulated + (_now() - start);
  }

  void resume() => _start ??= _now();

  void pause() {
    _accumulated = elapsed;
    _start = null;
  }

  void reset() {
    _accumulated = Duration.zero;
    _start = null;
  }
}
