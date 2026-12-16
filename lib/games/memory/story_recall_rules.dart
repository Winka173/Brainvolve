import '../../content/content_index.dart';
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
          stories(language).first,
          StoryRecallTier.starter,
          language,
          SeededRandom(150),
        ),
      ]);

  static const gameId = 'MEM14';
  static const generatorVersion = 2;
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
    final content = [...stories(language)];
    random.shuffle(content);
    return List.unmodifiable([
      for (final passage in content.take(tier.rounds))
        _localize(passage, tier, language, random),
    ]);
  }

  /// Stories in [language]: the authored bilingual passages for English and
  /// Vietnamese, otherwise `content/<code>/stories.txt`.
  static List<StoryText> stories(WordLanguage language) =>
      _stories[language] ??= switch (language) {
        WordLanguage.english => [
          for (final p in storyPassages)
            (
              title: p.titleEnglish,
              paragraphs: [p.shortEnglish, p.detailEnglish, p.extraEnglish],
              questions: [
                for (final q in p.questions)
                  (
                    prompt: q.english,
                    answer: q.answerEnglish,
                    alternatives: q.alternativesEnglish,
                  ),
              ],
            ),
          ...parseStories(addedText(language, ContentKey.stories) ?? ''),
        ],
        WordLanguage.vietnamese => [
          for (final p in storyPassages)
            (
              title: p.titleVietnamese,
              paragraphs: [
                p.shortVietnamese,
                p.detailVietnamese,
                p.extraVietnamese,
              ],
              questions: [
                for (final q in p.questions)
                  (
                    prompt: q.vietnamese,
                    answer: q.answerVietnamese,
                    alternatives: q.alternativesVietnamese,
                  ),
              ],
            ),
          ...parseStories(addedText(language, ContentKey.stories) ?? ''),
        ],
        _ => parseStories(contentText(language, ContentKey.stories) ?? ''),
      };

  static final _stories = <WordLanguage, List<StoryText>>{};

  /// Languages with enough stories for every tier.
  static List<WordLanguage> get languages => [
    for (final language in WordLanguage.values)
      if (stories(language).length >= StoryRecallTier.advanced.rounds) language,
  ];

  static StoryRecallRound _localize(
    StoryText story,
    StoryRecallTier tier,
    WordLanguage language,
    SeededRandom random,
  ) {
    final paragraphs = story.paragraphs.take(tier.depth).toList();
    final questions = <StoryQuestion>[];
    for (final (index, source) in story.questions.take(tier.depth).indexed) {
      final options = [
        source.answer,
        ...source.alternatives.take(tier.options - 1),
      ];
      random.shuffle(options);
      questions.add((
        prompt: source.prompt,
        options: List.unmodifiable(options),
        answer: options.indexOf(source.answer),
        paragraph: index,
      ));
    }
    return StoryRecallRound(story.title, paragraphs, questions);
  }
}

/// One story in one language: three paragraphs, one question each.
typedef StoryText = ({
  String title,
  List<String> paragraphs,
  List<({String prompt, String answer, List<String> alternatives})> questions,
});

/// Reads stories: blocks separated by blank lines, each "# title", three
/// "> paragraph" lines and three "? question | answer | alt; alt; alt"
/// lines (alternatives are separated by semicolons).
List<StoryText> parseStories(String text) => [
  if (text.trim().isNotEmpty)
    for (final block in text.trim().split(RegExp(r'\n\s*\n')))
      () {
        final lines = [
          for (final l in block.trim().split('\n'))
            if (l.trim().isNotEmpty) l.trim(),
        ];
        return (
          title: lines.first.substring(1).trim(),
          paragraphs: [
            for (final l in lines)
              if (l.startsWith('>')) l.substring(1).trim(),
          ],
          questions: [
            for (final l in lines)
              if (l.startsWith('?'))
                () {
                  final parts = l.substring(1).split('|');
                  return (
                    prompt: parts[0].trim(),
                    answer: parts[1].trim(),
                    alternatives: [
                      for (final a in parts[2].split(';')) a.trim(),
                    ],
                  );
                }(),
          ],
        );
      }(),
];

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
