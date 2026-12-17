import '../../content/content_index.dart';
import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import 'brevity_content.dart';
import 'brevity_more.dart';
import 'word_builder_rules.dart';

/// Brevity: tap the one word a sentence does not need.
enum BrevityTier {
  starter(6),
  standard(8),
  advanced(10);

  const BrevityTier(this.rounds);

  final int rounds;
}

final class BrevityItem {
  BrevityItem.parse(String line)
    : words = List.unmodifiable(
        line.split(' ').map((w) => w.startsWith('*') ? w.substring(1) : w),
      ),
      extra = line.split(' ').indexWhere((w) => w.startsWith('*'));

  final List<String> words;

  /// Index of the word that can go.
  final int extra;

  String get trimmed => [
    for (var i = 0; i < words.length; i++)
      if (i != extra) words[i],
  ].join(' ');
}

final class BrevityDeck {
  BrevityDeck({
    required int seed,
    required BrevityTier tier,
    required this.language,
  }) : items = _generate(seed, tier, language);

  BrevityDeck.practice(this.language)
    : items = List.unmodifiable([BrevityItem.parse(content(language).first)]);

  static const gameId = 'LAN19';
  static const generatorVersion = 7;
  static const maxSeed = SeededRandom.maxSeed;

  final WordLanguage language;
  final List<BrevityItem> items;

  static List<String> content(WordLanguage language) => _other[language] ??= [
    ...switch (language) {
      WordLanguage.english => const [...brevityEnglish, ...brevityMoreEnglish],
      WordLanguage.vietnamese => const [
        ...brevityVietnamese,
        ...brevityMoreVietnamese,
      ],
      _ => const <String>[],
    },
    for (final line in (contentText(language, ContentKey.brevity) ?? '').split(
      '\n',
    ))
      if (line.trim().isNotEmpty) line.trim(),
  ];

  static final _other = <WordLanguage, List<String>>{};

  /// Languages with Brevity sentences.
  static List<WordLanguage> get languages => [
    WordLanguage.english,
    WordLanguage.vietnamese,
    ...languagesWith(const [
      ContentKey.brevity,
    ]).where((l) => l != WordLanguage.english && l != WordLanguage.vietnamese),
  ];

  static List<BrevityItem> _generate(
    int seed,
    BrevityTier tier,
    WordLanguage language,
  ) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final lines = [...content(language)];
    random.shuffle(lines);
    return List.unmodifiable(lines.take(tier.rounds).map(BrevityItem.parse));
  }
}

/// Single-character actions: a word letter ('A' is word 0) picks it,
/// [advanceAction] moves on.
final class BrevityRun implements RoundRun {
  BrevityRun(this.deck);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static String wordAction(int word) => String.fromCharCode(65 + word);

  final BrevityDeck deck;
  var _round = 0;
  var _correct = 0;
  int? _picked;

  BrevityItem get item => deck.items[_round];
  int? get picked => _picked;
  int get totalCorrect => _correct;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.items.length;
  @override
  bool get reviewing => _picked != null;
  @override
  bool get correct => _picked == item.extra;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * _correct / roundCount).round();

  @override
  bool canApply(String action) {
    if (action.length != 1) return false;
    if (action == advanceAction) return reviewing && !complete;
    if (reviewing) return false;
    final word = action.codeUnitAt(0) - 65;
    return word >= 0 && word < item.words.length;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    if (action == advanceAction) {
      _round++;
      _picked = null;
    } else {
      _picked = action.codeUnitAt(0) - 65;
      if (correct) _correct++;
    }
    return true;
  }
}
