import '../../content/content_index.dart';
import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'language_choice.dart';

export 'language_choice.dart' show ContentLanguage, LanguageChoiceRun;

enum SynonymMatchTier {
  starter(rounds: 8, choices: 3),
  standard(rounds: 10, choices: 4),
  advanced(rounds: 12, choices: 4);

  const SynonymMatchTier({required this.rounds, required this.choices});

  final int rounds;
  final int choices;
}

/// Parses one group per line, words separated by commas.
List<List<String>> parseGroups(String source) => [
  for (final line in source.split('\n'))
    if (line.trim().isNotEmpty)
      [for (final word in line.split(',')) word.trim()],
];

final synonymGroups = ContentItems(ContentKey.synonyms, parseGroups);

final class SynonymQuestion implements ChoiceQuestion {
  SynonymQuestion(this.word, Iterable<String> choices, this.answer)
    : choices = List.unmodifiable(choices);

  final String word;
  final List<String> choices;
  final String answer;

  @override
  int get answerIndex => choices.indexOf(answer);
  @override
  int get optionCount => choices.length;
}

final class SynonymMatchDeck {
  SynonymMatchDeck({required this.seed, required this.tier}) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
  }

  static const gameId = 'LAN03';
  static const generatorVersion = 2;
  static const maxSeed = SeededRandom.maxSeed;

  final int seed;
  final SynonymMatchTier tier;

  /// Questions for [language]: each target's answer comes from its own
  /// group and every distractor from a different group, so exactly one
  /// choice shares the target's meaning.
  List<SynonymQuestion> build(ContentLanguage language) {
    final random = SeededRandom(seed);
    final groups = synonymGroups[language]!;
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
          return SynonymQuestion(group[0], choices, group[1]);
        }(),
    ];
  }

  static List<SynonymQuestion> practice(ContentLanguage language) =>
      switch (language) {
        WordLanguage.english => [
          SynonymQuestion('big', const ['tiny', 'large', 'quiet'], 'large'),
        ],
        WordLanguage.vietnamese => [
          SynonymQuestion('nhanh', const [
            'mau',
            'chậm chạp',
            'yên lặng',
          ], 'mau'),
        ],
        _ => SynonymMatchDeck(
          seed: 1,
          tier: SynonymMatchTier.values.first,
        ).build(language).take(1).toList(),
      };
}

final class SynonymMatchRun extends LanguageChoiceRun<SynonymQuestion> {
  SynonymMatchRun(SynonymMatchDeck this.deck)
    : super(deck.build, deck.tier.rounds);

  SynonymMatchRun.practice() : deck = null, super(SynonymMatchDeck.practice, 1);

  static const scoreVersion = 1;

  final SynonymMatchDeck? deck;
}
