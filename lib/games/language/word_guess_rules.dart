import 'package:characters/characters.dart';

import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'word_builder_rules.dart';

/// Word Guess: find a hidden word in a few guesses from letter colours.
enum WordGuessTier {
  starter(4, 3, 6, 2),
  standard(5, 3, 6, 3),
  advanced(5, 4, 5, 3);

  const WordGuessTier(
    this._englishLength,
    this._vietnameseLength,
    this.guesses,
    this.rounds,
  );

  final int _englishLength;
  final int _vietnameseLength;
  final int guesses;
  final int rounds;

  /// Letters in the hidden word (Vietnamese words are shorter).
  int length(WordLanguage language) =>
      language.compact ? _vietnameseLength : _englishLength;
}

/// The colour of one guessed letter.
enum LetterMark { absent, present, correct }

/// Marks [guess] against [answer] the usual way: exact letters first, then
/// letters elsewhere in the word, each answer letter used at most once.
List<LetterMark> markGuess(List<String> guess, List<String> answer) {
  final marks = List.filled(guess.length, LetterMark.absent);
  final spare = <String, int>{};
  for (var i = 0; i < guess.length; i++) {
    if (guess[i] == answer[i]) {
      marks[i] = LetterMark.correct;
    } else {
      spare.update(answer[i], (n) => n + 1, ifAbsent: () => 1);
    }
  }
  for (var i = 0; i < guess.length; i++) {
    if (marks[i] == LetterMark.correct) continue;
    final left = spare[guess[i]] ?? 0;
    if (left > 0) {
      marks[i] = LetterMark.present;
      spare[guess[i]] = left - 1;
    }
  }
  return marks;
}

final class WordGuessDeck {
  WordGuessDeck({
    required int seed,
    required WordGuessTier tier,
    required this.language,
  }) : answers = _generate(seed, tier, language),
       length = tier.length(language),
       keyboard = keyboardFor(language, tier.length(language));

  WordGuessDeck._(this.language, this.length, this.answers, this.keyboard);

  /// One short word: a fixed one in English and Vietnamese, otherwise the
  /// first answer of the easiest generated deck.
  factory WordGuessDeck.practice(WordLanguage language) {
    final fixed = switch (language) {
      WordLanguage.english => 'cat',
      WordLanguage.vietnamese => 'nhà',
      _ => null,
    };
    if (fixed != null) {
      return WordGuessDeck._(
        language,
        3,
        List.unmodifiable([fixed]),
        keyboardFor(language, 3),
      );
    }
    final tier = WordGuessTier.values.first;
    final length = tier.length(language);
    return WordGuessDeck._(
      language,
      length,
      List.unmodifiable([_generate(1, tier, language).first]),
      keyboardFor(language, length),
    );
  }

  static const gameId = 'LAN17';
  static const generatorVersion = 3;
  static const maxSeed = SeededRandom.maxSeed;

  final WordLanguage language;
  final int length;
  final List<String> answers;

  /// Letters offered on the on-screen keyboard: every letter of the words of
  /// this length, so any answer can be typed.
  final List<String> keyboard;

  static List<String> keyboardFor(WordLanguage language, int length) {
    final letters = {
      for (final w in WordBoard.lexicon(language))
        if (w.characters.length == length) ...w.characters,
      if (language == WordLanguage.english)
        ...'abcdefghijklmnopqrstuvwxyz'.characters,
    }.toList()..sort();
    return List.unmodifiable(letters);
  }

  static List<String> _generate(
    int seed,
    WordGuessTier tier,
    WordLanguage language,
  ) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    // Answers come from the everyday list; guesses may use any known word.
    final pool = [
      for (final w in WordBoard.commonWords(language))
        if (w.characters.length == tier.length(language)) w,
    ]..sort();
    random.shuffle(pool);
    return List.unmodifiable(pool.take(tier.rounds));
  }
}

/// Single-character actions: a keyboard letter types it, [deleteAction]
/// removes the last letter, [submitAction] checks a full guess and
/// [advanceAction] moves on after a word is solved or out of guesses.
final class WordGuessRun implements RoundRun {
  WordGuessRun(this.deck, this.guesses);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const deleteAction = '<';
  static const submitAction = '.';

  final WordGuessDeck deck;

  /// Guesses allowed per word.
  final int guesses;
  final _rows = <List<List<String>>>[];
  final _typing = <String>[];
  var _round = 0;
  var _reviewing = false;

  String get answer => deck.answers[_round];
  List<String> get answerLetters => answer.characters.toList();
  List<List<String>> get rows =>
      List.unmodifiable(_round < _rows.length ? _rows[_round] : const []);
  List<String> get typing => List.unmodifiable(_typing);
  bool get solved => rows.isNotEmpty && rows.last.join() == answer;

  /// Guesses used on each finished word, or null where it was not found.
  List<int?> get results => [
    for (var i = 0; i < _rows.length; i++)
      if (i < _round || (i == _round && _reviewing))
        _rows[i].isNotEmpty && _rows[i].last.join() == deck.answers[i]
            ? _rows[i].length
            : null,
  ];

  /// The best mark seen so far for each keyboard letter.
  Map<String, LetterMark> get keyMarks {
    final marks = <String, LetterMark>{};
    for (final row in rows) {
      final rowMarks = markGuess(row, answerLetters);
      for (var i = 0; i < row.length; i++) {
        final old = marks[row[i]];
        if (old == null || rowMarks[i].index > old.index) {
          marks[row[i]] = rowMarks[i];
        }
      }
    }
    return marks;
  }

  @override
  int get round => _round;
  @override
  int get roundCount => deck.answers.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get correct => reviewing && solved;
  @override
  bool get complete => reviewing && round + 1 == roundCount;

  /// A word found on the first guess is worth 1, on the last guess about
  /// half, and a missed word 0.
  @override
  int get points {
    var sum = 0.0;
    for (final used in results) {
      if (used != null) sum += 1 - .5 * (used - 1) / (guesses - 1);
    }
    return (100 * sum / roundCount).round();
  }

  @override
  bool canApply(String action) {
    if (action.characters.length != 1) return false;
    if (action == advanceAction) return reviewing && !complete;
    if (reviewing) return false;
    if (action == deleteAction) return _typing.isNotEmpty;
    if (action == submitAction) return _typing.length == deck.length;
    return _typing.length < deck.length && deck.keyboard.contains(action);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    while (_rows.length <= _round) {
      _rows.add([]);
    }
    switch (action) {
      case advanceAction:
        _round++;
        _typing.clear();
        _reviewing = false;
      case deleteAction:
        _typing.removeLast();
      case submitAction:
        _rows[_round].add([..._typing]);
        _typing.clear();
        if (solved || _rows[_round].length >= guesses) _reviewing = true;
      default:
        _typing.add(action);
    }
    return true;
  }
}
