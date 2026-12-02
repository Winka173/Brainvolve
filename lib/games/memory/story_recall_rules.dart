import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import '../language/word_builder_rules.dart';
import 'story_recall_content.dart';

enum StoryRecallTier {
  starter(4, 1, 1, 3),
  standard(5, 2, 2, 4),
  advanced(6, 3, 4, 4);

  const StoryRecallTier(
    this.rounds,
    this.depth,
    this.delaySeconds,
    this.options,
  );

  final int rounds;
  final int depth;
  final int delaySeconds;
  final int options;
}

typedef StoryQuestion = ({
  String prompt,
  List<String> options,
  int answer,
  int paragraph,
});

final class StoryRecallRound {
  StoryRecallRound(
    this.title,
    List<String> paragraphs,
    List<StoryQuestion> questions,
  ) : paragraphs = List.unmodifiable(paragraphs),
      questions = List.unmodifiable(questions);

  final String title;
  final List<String> paragraphs;
  final List<StoryQuestion> questions;
}

final class StoryRecallDeck {
  StoryRecallDeck({
    required int seed,
    required StoryRecallTier tier,
    required this.language,
  }) : delay = Duration(seconds: tier.delaySeconds),
       rounds = _generate(seed, tier, language);

  StoryRecallDeck.practice(this.language)
    : delay = const Duration(seconds: 1),
      rounds = List.unmodifiable([
        _localize(
          storyPassages.first,
          StoryRecallTier.starter,
          language,
          SeededRandom(150),
        ),
      ]);

  static const gameId = 'MEM14';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final WordLanguage language;
  final Duration delay;
  final List<StoryRecallRound> rounds;

  static List<StoryRecallRound> _generate(
    int seed,
    StoryRecallTier tier,
    WordLanguage language,
  ) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final content = [...storyPassages];
    random.shuffle(content);
    return List.unmodifiable([
      for (final passage in content.take(tier.rounds))
        _localize(passage, tier, language, random),
    ]);
  }

  static StoryRecallRound _localize(
    StoryPassage passage,
    StoryRecallTier tier,
    WordLanguage language,
    SeededRandom random,
  ) {
    final en = language == WordLanguage.english;
    final paragraphs = [
      en ? passage.shortEnglish : passage.shortVietnamese,
      if (tier.depth >= 2)
        en ? passage.detailEnglish : passage.detailVietnamese,
      if (tier.depth >= 3) en ? passage.extraEnglish : passage.extraVietnamese,
    ];
    final questions = <StoryQuestion>[];
    for (final (index, source) in passage.questions.take(tier.depth).indexed) {
      final correct = en ? source.answerEnglish : source.answerVietnamese;
      final alternatives = en
          ? source.alternativesEnglish
          : source.alternativesVietnamese;
      final options = [correct, ...alternatives.take(tier.options - 1)];
      random.shuffle(options);
      questions.add((
        prompt: en ? source.english : source.vietnamese,
        options: List.unmodifiable(options),
        answer: options.indexOf(correct),
        paragraph: index,
      ));
    }
    return StoryRecallRound(
      en ? passage.titleEnglish : passage.titleVietnamese,
      paragraphs,
      questions,
    );
  }
}

enum StoryRecallPhase { read, delay, questions, review }

final class StoryRecallRun implements RoundRun {
  StoryRecallRun(this.deck);

  static const scoreVersion = 1;
  static const hideAction = 'h';
  static const askAction = 'a';
  static const advanceAction = ChoiceRun.advanceAction;

  final StoryRecallDeck deck;
  final _answers = <int>[];
  var _phase = StoryRecallPhase.read;
  var _round = 0;
  var _correct = 0;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.rounds.length;
  @override
  bool get reviewing => phase == StoryRecallPhase.review;
  @override
  bool get correct => reviewing && currentHits == story.questions.length;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * hits / opportunities).round();

  StoryRecallPhase get phase => _phase;
  StoryRecallRound get story => deck.rounds[round];
  StoryQuestion get current => story.questions[_answers.length];
  List<int> get answers => List.unmodifiable(_answers);
  int get hits => _correct;
  int get opportunities =>
      deck.rounds.fold(0, (sum, story) => sum + story.questions.length);
  int get currentHits => _answers.indexed
      .where((entry) => entry.$2 == story.questions[entry.$1].answer)
      .length;

  @override
  bool canApply(String action) => switch (phase) {
    StoryRecallPhase.read => action == hideAction,
    StoryRecallPhase.delay => action == askAction,
    StoryRecallPhase.questions => [
      '0',
      '1',
      '2',
      '3',
    ].take(current.options.length).contains(action),
    StoryRecallPhase.review => action == advanceAction && !complete,
  };

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case hideAction:
        _phase = StoryRecallPhase.delay;
      case askAction:
        _phase = StoryRecallPhase.questions;
      case advanceAction:
        _answers.clear();
        _round++;
        _phase = StoryRecallPhase.read;
      default:
        _answers.add(int.parse(action));
        if (_answers.length == story.questions.length) {
          _correct += currentHits;
          _phase = StoryRecallPhase.review;
        }
    }
    return true;
  }
}
