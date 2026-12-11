import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'language_choice.dart';
import 'vocabulary_recall_content.dart';

export 'language_choice.dart' show ContentLanguage, LanguageChoiceRun;

enum VocabularyRecallTier {
  starter(rounds: 8, choices: 3),
  standard(rounds: 10, choices: 4),
  advanced(rounds: 12, choices: 4);

  const VocabularyRecallTier({required this.rounds, required this.choices});

  final int rounds;
  final int choices;
}

/// A sentence with one gap, its answer and authored non-fitting words.
typedef GapItem = ({String sentence, String answer, List<String> distractors});

List<GapItem> parseGaps(String source) => [
  for (final line in source.split('\n'))
    if (line.trim().isNotEmpty)
      () {
        final parts = line.split('|');
        return (
          sentence: parts[0].trim(),
          answer: parts[1].trim(),
          distractors: [for (final d in parts[2].split(',')) d.trim()],
        );
      }(),
];

final definitionItems = {
  ContentLanguage.english: parseGaps(englishDefinitions),
  ContentLanguage.vietnamese: parseGaps(vietnameseDefinitions),
};

final class GapQuestion implements ChoiceQuestion {
  GapQuestion(this.item, Iterable<String> choices)
    : choices = List.unmodifiable(choices);

  final GapItem item;
  final List<String> choices;

  @override
  int get answerIndex => choices.indexOf(item.answer);
  @override
  int get optionCount => choices.length;
}

final class VocabularyRecallDeck {
  VocabularyRecallDeck({required this.seed, required this.tier}) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
  }

  static const gameId = 'LAN10';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final int seed;
  final VocabularyRecallTier tier;

  /// Questions for [language], each offering the answer with only that
  /// sentence's own authored distractors.
  List<GapQuestion> build(ContentLanguage language) {
    final random = SeededRandom(seed);
    final items = definitionItems[language]!;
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
          return GapQuestion(item, choices);
        }(),
    ];
  }

  static List<GapQuestion> practice(ContentLanguage language) {
    final item = definitionItems[language]!.first;
    return [
      GapQuestion(item, [item.answer, ...item.distractors.take(2)]),
    ];
  }
}

final class VocabularyRecallRun extends LanguageChoiceRun<GapQuestion> {
  VocabularyRecallRun(VocabularyRecallDeck this.deck)
    : super(deck.build, deck.tier.rounds);

  VocabularyRecallRun.practice()
    : deck = null,
      super(VocabularyRecallDeck.practice, 1);

  static const scoreVersion = 1;

  final VocabularyRecallDeck? deck;
}
