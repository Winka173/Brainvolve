import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'language_choice.dart';
import 'reading_comprehension_content.dart';

export 'language_choice.dart' show ContentLanguage, LanguageChoiceRun;

enum ReadingComprehensionTier {
  starter(rounds: 6, choices: 3),
  standard(rounds: 8, choices: 4),
  advanced(rounds: 10, choices: 4);

  const ReadingComprehensionTier({required this.rounds, required this.choices});

  final int rounds;
  final int choices;
}

/// A question about [passage] whose [answer] follows from [evidence].
typedef ReadingItem = ({
  String passage,
  String question,
  String answer,
  List<String> distractors,
  String evidence,
});

List<ReadingItem> parsePassages(String source) {
  final out = <ReadingItem>[];
  var passage = '';
  for (final line in source.split('\n')) {
    final text = line.trim();
    if (text.isEmpty) continue;
    if (text.startsWith('#')) {
      passage = text.substring(1).trim();
      continue;
    }
    final parts = text.split('|');
    out.add((
      passage: passage,
      question: parts[0].trim(),
      answer: parts[1].trim(),
      distractors: [for (final d in parts[2].split(',')) d.trim()],
      evidence: parts[3].trim(),
    ));
  }
  return out;
}

final inferenceItems = {
  ContentLanguage.english: parsePassages(englishInferences),
  ContentLanguage.vietnamese: parsePassages(vietnameseInferences),
};

final class ReadingQuestion implements ChoiceQuestion {
  ReadingQuestion(this.item, Iterable<String> choices)
    : choices = List.unmodifiable(choices);

  final ReadingItem item;
  final List<String> choices;

  @override
  int get answerIndex => choices.indexOf(item.answer);
  @override
  int get optionCount => choices.length;
}

final class ReadingComprehensionDeck {
  ReadingComprehensionDeck({required this.seed, required this.tier}) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
  }

  static const gameId = 'LAN09';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final int seed;
  final ReadingComprehensionTier tier;

  /// Questions for [language], each with its own authored distractors.
  List<ReadingQuestion> build(ContentLanguage language) {
    final random = SeededRandom(seed);
    final items = inferenceItems[language]!;
    final order = [for (var i = 0; i < items.length; i++) i];
    random.shuffle(order);
    return [
      for (final i in order.take(tier.rounds))
        () {
          final item = items[i];
          final wrong = [...item.distractors];
          random.shuffle(wrong);
          final choices = [item.answer, ...wrong.take(tier.choices - 1)];
          random.shuffle(choices);
          return ReadingQuestion(item, choices);
        }(),
    ];
  }

  static List<ReadingQuestion> practice(ContentLanguage language) {
    final item = inferenceItems[language]!.first;
    return [
      ReadingQuestion(item, [item.answer, ...item.distractors.take(2)]),
    ];
  }
}

final class ReadingComprehensionRun extends LanguageChoiceRun<ReadingQuestion> {
  ReadingComprehensionRun(ReadingComprehensionDeck this.deck)
    : super(deck.build, deck.tier.rounds);

  ReadingComprehensionRun.practice()
    : deck = null,
      super(ReadingComprehensionDeck.practice, 1);

  static const scoreVersion = 1;

  final ReadingComprehensionDeck? deck;
}
