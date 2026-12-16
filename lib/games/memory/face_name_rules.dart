import '../../content/content_index.dart';
import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import '../language/word_builder_rules.dart';

enum PortraitHair { bob, crop, curls, bun, waves }

enum PortraitAccessory { glasses, earrings, headband, scarf }

enum PortraitShape { oval, round, angular }

final class FictionalPortrait {
  const FictionalPortrait(this.hair, this.accessory);

  final PortraitHair hair;
  final PortraitAccessory accessory;
  int get id => hair.index * PortraitAccessory.values.length + accessory.index;
  PortraitShape get shape =>
      PortraitShape.values[(hair.index + accessory.index) % 3];
}

final class FaceBinding {
  const FaceBinding(this.portrait, this.name);

  final FictionalPortrait portrait;
  final String name;
}

enum FaceNameTier {
  starter(4, 3, 5, 0, 1),
  standard(5, 4, 7, 1, 2),
  advanced(6, 5, 9, 2, 3);

  const FaceNameTier(
    this.rounds,
    this.pairs,
    this.options,
    this.similarPairs,
    this.delaySeconds,
  );

  final int rounds;
  final int pairs;
  final int options;
  final int similarPairs;
  final int delaySeconds;
}

final class FaceNamePuzzle {
  FaceNamePuzzle._(
    List<FaceBinding> study,
    List<FaceBinding> query,
    List<String> options,
  ) : study = List.unmodifiable(study),
      query = List.unmodifiable(query),
      options = List.unmodifiable(options);

  final List<FaceBinding> study;
  final List<FaceBinding> query;
  final List<String> options;
}

final class FaceNameDeck {
  FaceNameDeck({
    required int seed,
    required FaceNameTier tier,
    required this.language,
  }) : delay = Duration(seconds: tier.delaySeconds),
       puzzles = _generate(seed, tier, language);

  FaceNameDeck.practice(this.language)
    : delay = const Duration(seconds: 1),
      puzzles = List.unmodifiable([_practice(language)]);

  static const gameId = 'MEM07';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final WordLanguage language;
  final Duration delay;
  final List<FaceNamePuzzle> puzzles;

  static const _authored = {
    WordLanguage.english: [
      'Ari',
      'Casey',
      'Ellis',
      'Jamie',
      'Jordan',
      'Quinn',
      'Sam',
      'Avery',
      'Morgan',
      'Rowan',
      'Blair',
      'Robin',
      'Drew',
      'Jules',
      'Lee',
      'Alex',
      'Micah',
      'Bailey',
      'Reese',
      'Cory',
      'River',
      'Harper',
      'Parker',
      'Taylor',
    ],
    WordLanguage.vietnamese: [
      'An',
      'Bảo',
      'Chi',
      'Duy',
      'Giang',
      'Hải',
      'Khánh',
      'Lan',
      'Linh',
      'Minh',
      'Ngọc',
      'Phúc',
      'Quân',
      'Tâm',
      'Trúc',
      'Vân',
      'Yến',
      'Mai',
      'Nhi',
      'Sơn',
      'Thảo',
      'Việt',
      'Hà',
      'Đức',
    ],
  };

  static final _other = <WordLanguage, List<String>>{};

  /// Given names: authored lists for English and Vietnamese, otherwise
  /// `content/<code>/names.txt` (one name per line).
  static List<String> _names(WordLanguage language) =>
      _authored[language] ??
      (_other[language] ??= [
        for (final line
            in (contentText(language, ContentKey.names) ?? '').split(
              RegExp(r'\n'),
            ))
          if (line.trim().isNotEmpty) line.trim(),
      ]);

  /// Languages with enough names for every tier.
  static List<WordLanguage> get languages => [
    for (final language in WordLanguage.values)
      if (_names(language).length >= 7) language,
  ];

  static FaceNamePuzzle _practice(WordLanguage language) {
    final names = _names(language);
    final first = FaceBinding(
      const FictionalPortrait(PortraitHair.curls, PortraitAccessory.glasses),
      names[0],
    );
    final second = FaceBinding(
      const FictionalPortrait(PortraitHair.curls, PortraitAccessory.scarf),
      names[1],
    );
    return FaceNamePuzzle._([first, second], [second, first], [
      names[2],
      names[0],
      names[1],
    ]);
  }

  static List<FaceNamePuzzle> _generate(
    int seed,
    FaceNameTier tier,
    WordLanguage language,
  ) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++)
        _round(random, tier, language),
    ]);
  }

  static FaceNamePuzzle _round(
    SeededRandom random,
    FaceNameTier tier,
    WordLanguage language,
  ) {
    final hairstyles = [...PortraitHair.values];
    final names = [..._names(language)];
    random.shuffle(hairstyles);
    random.shuffle(names);
    final portraits = <FictionalPortrait>[];
    for (final (index, hair)
        in hairstyles.take(tier.pairs - tier.similarPairs).indexed) {
      final accessories = [...PortraitAccessory.values];
      random.shuffle(accessories);
      for (final accessory in accessories.take(
        index < tier.similarPairs ? 2 : 1,
      )) {
        portraits.add(FictionalPortrait(hair, accessory));
      }
    }
    random.shuffle(portraits);
    final study = [
      for (final (index, portrait) in portraits.indexed)
        FaceBinding(portrait, names[index]),
    ];
    final options = names.take(tier.options).toList();
    final query = [...study];
    random.shuffle(options);
    random.shuffle(query);
    return FaceNamePuzzle._(study, query, options);
  }
}

enum FaceNamePhase { study, delay, matching, review }

final class FaceNameRun implements RoundRun {
  FaceNameRun(this.deck);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const hideAction = 'h';
  static const revealAction = 'r';
  static const undoAction = 'u';
  static const submitAction = 's';

  final FaceNameDeck deck;
  final _chosen = <int>[];
  var _phase = FaceNamePhase.study;
  var _round = 0;
  var _hits = 0;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.puzzles.length;
  @override
  bool get reviewing => phase == FaceNamePhase.review;
  @override
  bool get correct => reviewing && roundHits == puzzle.query.length;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * hits / opportunities).round();

  FaceNamePhase get phase => _phase;
  FaceNamePuzzle get puzzle => deck.puzzles[round];
  int get count => _chosen.length;
  bool get hasAll => count == puzzle.query.length;
  FaceBinding get current =>
      puzzle.query[count.clamp(0, puzzle.query.length - 1)];
  List<String> get answers =>
      List.unmodifiable(_chosen.map((index) => puzzle.options[index]));
  int get hits => _hits;
  int get opportunities =>
      deck.puzzles.fold(0, (sum, puzzle) => sum + puzzle.query.length);
  int get roundHits => _chosen.indexed
      .where(
        (answer) => puzzle.options[answer.$2] == puzzle.query[answer.$1].name,
      )
      .length;

  @override
  bool canApply(String action) => switch (phase) {
    FaceNamePhase.study => action == hideAction,
    FaceNamePhase.delay => action == revealAction,
    FaceNamePhase.matching when action == submitAction => hasAll,
    FaceNamePhase.matching when action == undoAction => _chosen.isNotEmpty,
    FaceNamePhase.matching => _canChoose(action),
    FaceNamePhase.review => action == advanceAction && !complete,
  };

  bool _canChoose(String action) {
    final index = int.tryParse(action);
    return !hasAll &&
        index != null &&
        index >= 0 &&
        index < puzzle.options.length &&
        action == '$index' &&
        !_chosen.contains(index);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case hideAction:
        _phase = FaceNamePhase.delay;
      case revealAction:
        _phase = FaceNamePhase.matching;
      case submitAction:
        _phase = FaceNamePhase.review;
        _hits += roundHits;
      case undoAction:
        _chosen.removeLast();
      case advanceAction:
        _round++;
        _chosen.clear();
        _phase = FaceNamePhase.study;
      default:
        _chosen.add(int.parse(action));
    }
    return true;
  }
}
