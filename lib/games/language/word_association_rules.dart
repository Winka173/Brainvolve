import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'language_choice.dart';
import 'word_association_content.dart';

export 'language_choice.dart' show ContentLanguage, LanguageChoiceRun;

enum WordAssociationTier {
  starter(rounds: 8, choices: 3),
  standard(rounds: 10, choices: 4),
  advanced(rounds: 12, choices: 4);

  const WordAssociationTier({required this.rounds, required this.choices});

  final int rounds;
  final int choices;
}

/// One stated fact: [word] relates to [answer] by [relation].
typedef Association = ({
  String relation,
  String phrase,
  String word,
  String answer,
});

List<Association> parseAssociations(String source) {
  final out = <Association>[];
  var relation = '', phrase = '';
  for (final line in source.split('\n')) {
    final text = line.trim();
    if (text.isEmpty) continue;
    if (text.startsWith('@')) {
      final parts = text.substring(1).split(':');
      relation = parts[0].trim();
      phrase = parts[1].trim();
      continue;
    }
    final parts = text.split('|');
    out.add((
      relation: relation,
      phrase: phrase,
      word: parts[0].trim(),
      answer: parts[1].trim(),
    ));
  }
  return out;
}

final associations = {
  ContentLanguage.english: parseAssociations(englishAssociations),
  ContentLanguage.vietnamese: parseAssociations(vietnameseAssociations),
};

final class AssociationQuestion implements ChoiceQuestion {
  AssociationQuestion(this.fact, Iterable<String> choices)
    : choices = List.unmodifiable(choices);

  final Association fact;
  final List<String> choices;

  @override
  int get answerIndex => choices.indexOf(fact.answer);
  @override
  int get optionCount => choices.length;
}

final class WordAssociationDeck {
  WordAssociationDeck({required this.seed, required this.tier}) {
    if (seed < 1 || seed > maxSeed) throw ArgumentError.value(seed, 'seed');
  }

  static const gameId = 'LAN05';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final int seed;
  final WordAssociationTier tier;

  /// Questions for [language]. The relation is stated, and distractors are
  /// other answers of the same relation, so the stated fact decides.
  List<AssociationQuestion> build(ContentLanguage language) {
    final random = SeededRandom(seed);
    final facts = associations[language]!;
    final order = [for (var i = 0; i < facts.length; i++) i];
    random.shuffle(order);
    return [
      for (final i in order.take(tier.rounds))
        () {
          final fact = facts[i];
          final others = [
            for (final f in facts)
              if (f.relation == fact.relation && f.answer != fact.answer)
                f.answer,
          ];
          random.shuffle(others);
          final choices = [fact.answer, ...others.take(tier.choices - 1)];
          random.shuffle(choices);
          return AssociationQuestion(fact, choices);
        }(),
    ];
  }

  static List<AssociationQuestion> practice(ContentLanguage language) {
    final fact = associations[language]!.first;
    final others = [
      for (final f in associations[language]!.skip(1).take(2)) f.answer,
    ];
    return [
      AssociationQuestion(fact, [fact.answer, ...others]),
    ];
  }
}

final class WordAssociationRun extends LanguageChoiceRun<AssociationQuestion> {
  WordAssociationRun(WordAssociationDeck this.deck)
    : super(deck.build, deck.tier.rounds);

  WordAssociationRun.practice()
    : deck = null,
      super(WordAssociationDeck.practice, 1);

  static const scoreVersion = 1;

  final WordAssociationDeck? deck;
}
