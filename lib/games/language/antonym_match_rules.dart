import '../../content/content_index.dart';
import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'language_choice.dart';

export 'language_choice.dart' show ContentLanguage, LanguageChoiceRun;

enum AntonymMatchTier {
  starter(rounds: 8, choices: 3),
  standard(rounds: 10, choices: 4),
  advanced(rounds: 12, choices: 4);

  const AntonymMatchTier({required this.rounds, required this.choices});

  final int rounds;
  final int choices;
}

/// Parses one pair per line, words separated by commas.
List<List<String>> parseGroups(String source) => [
  for (final line in source.split('\n'))
    if (line.trim().isNotEmpty)
      [for (final word in line.split(',')) word.trim()],
];

final antonymPairs = ContentItems(ContentKey.antonyms, parseGroups);

final class AntonymQuestion implements ChoiceQuestion {
  AntonymQuestion(this.word, Iterable<String> choices, this.answer)
    : choices = List.unmodifiable(choices);

  final String word;
  final List<String> choices;
  final String answer;

  @override
  int get answerIndex => choices.indexOf(answer);
  @override
  int get optionCount => choices.length;
}

final class AntonymMatchDeck {
  AntonymMatchDeck({required this.seed, required this.tier}) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
  }

  static const gameId = 'LAN04';
  static const generatorVersion = 3;
  static const maxSeed = SeededRandom.maxSeed;

  final int seed;
  final AntonymMatchTier tier;

  /// Questions for [language]: each target's answer is the other word of
  /// its pair and every distractor comes from a different pair, so exactly
  /// one choice is the target's opposite.
  List<AntonymQuestion> build(ContentLanguage language) {
    final random = SeededRandom(seed);
    final groups = antonymPairs[language]!;
    final order = [for (var i = 0; i < groups.length; i++) i];
    random.shuffle(order);
    return [
      for (final g in order.take(tier.rounds))
        () {
          final group = [...groups[g]];
          random.shuffle(group);
          final others = [
            for (var i = 0; i < groups.length; i++)
              if (i != g) i,
          ];
          random.shuffle(others);
          final distractors = [
            for (final o in others.take(tier.choices - 1))
              groups[o][random.next(groups[o].length)],
          ];
          final choices = [group[1], ...distractors];
          random.shuffle(choices);
          return AntonymQuestion(group[0], choices, group[1]);
        }(),
    ];
  }

  static List<AntonymQuestion> practice(ContentLanguage language) =>
      switch (language) {
        WordLanguage.english => [
          AntonymQuestion('hot', const ['cold', 'heavy', 'early'], 'cold'),
        ],
        WordLanguage.vietnamese => [
          AntonymQuestion('nóng', const ['lạnh', 'nặng', 'sớm'], 'lạnh'),
        ],
        _ => AntonymMatchDeck(
          seed: 1,
          tier: AntonymMatchTier.values.first,
        ).build(language).take(1).toList(),
      };
}

final class AntonymMatchRun extends LanguageChoiceRun<AntonymQuestion> {
  AntonymMatchRun(AntonymMatchDeck this.deck)
    : super(deck.build, deck.tier.rounds);

  AntonymMatchRun.practice() : deck = null, super(AntonymMatchDeck.practice, 1);

  static const scoreVersion = 1;

  final AntonymMatchDeck? deck;
}
