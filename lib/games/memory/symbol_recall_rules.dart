import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum GlyphShape { ring, spike, square, rhombus, cross, arch }

enum GlyphDetail { dot, split, slash }

typedef RecallGlyph = ({GlyphShape shape, GlyphDetail detail});

enum SymbolRecallTier {
  starter(4, 4, 4, 2, 6100),
  standard(5, 5, 6, 3, 5400),
  advanced(6, 7, 8, 4, 4900);

  const SymbolRecallTier(
    this.rounds,
    this.studyCount,
    this.trayCount,
    this.probeCount,
    this.exposureMs,
  );

  final int rounds;
  final int studyCount;
  final int trayCount;
  final int probeCount;
  final int exposureMs;
}

final class SymbolRecallPuzzle {
  SymbolRecallPuzzle._(List<RecallGlyph> study, List<RecallGlyph> tray)
    : study = List.unmodifiable(study),
      tray = List.unmodifiable(tray),
      target = Set.unmodifiable(tray.where(study.contains));

  final List<RecallGlyph> study;
  final List<RecallGlyph> tray;
  final Set<RecallGlyph> target;
}

final class SymbolRecallDeck {
  SymbolRecallDeck({required int seed, required SymbolRecallTier tier})
    : exposure = Duration(milliseconds: tier.exposureMs),
      rounds = _generate(seed, tier);

  SymbolRecallDeck.practice()
    : exposure = const Duration(seconds: 8),
      rounds = List.unmodifiable([
        SymbolRecallPuzzle._(
          const [
            (shape: GlyphShape.spike, detail: GlyphDetail.dot),
            (shape: GlyphShape.ring, detail: GlyphDetail.split),
            (shape: GlyphShape.arch, detail: GlyphDetail.slash),
          ],
          const [
            (shape: GlyphShape.spike, detail: GlyphDetail.dot),
            (shape: GlyphShape.ring, detail: GlyphDetail.dot),
            (shape: GlyphShape.ring, detail: GlyphDetail.split),
            (shape: GlyphShape.rhombus, detail: GlyphDetail.slash),
          ],
        ),
      ]);

  static const gameId = 'MEM13';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final Duration exposure;
  final List<SymbolRecallPuzzle> rounds;

  static List<SymbolRecallPuzzle> _generate(int seed, SymbolRecallTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++) _puzzle(random, tier),
    ]);
  }

  static SymbolRecallPuzzle _puzzle(
    SeededRandom random,
    SymbolRecallTier tier,
  ) {
    final forms = [
      for (final shape in GlyphShape.values)
        for (final detail in GlyphDetail.values) (shape: shape, detail: detail),
    ];
    random.shuffle(forms);
    final studied = forms.take(tier.studyCount).toList();
    final seen = studied.take(tier.probeCount).toList();
    final newSymbols = forms.skip(tier.studyCount).toList();
    if (tier != SymbolRecallTier.starter) {
      final shapes = seen.map((glyph) => glyph.shape).toSet();
      final similar = newSymbols
          .where((glyph) => shapes.contains(glyph.shape))
          .toList();
      newSymbols
        ..removeWhere(similar.contains)
        ..insertAll(0, similar);
    }
    final tray = [...seen, ...newSymbols.take(tier.trayCount - seen.length)];
    random.shuffle(tray);
    return SymbolRecallPuzzle._(studied, tray);
  }
}

enum SymbolRecallPhase { study, recall, review }

final class SymbolRecallRun implements RoundRun {
  SymbolRecallRun(this.deck);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const hideAction = 'h';
  static const undoAction = 'u';
  static const gradeAction = 's';

  final SymbolRecallDeck deck;
  final _answers = <bool>[];
  var _phase = SymbolRecallPhase.study;
  var _round = 0;
  var _hits = 0;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.rounds.length;
  @override
  bool get reviewing => phase == SymbolRecallPhase.review;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct => reviewing && roundHits == puzzle.tray.length;
  @override
  int get points => (100 * hits / opportunities).round();

  SymbolRecallPhase get phase => _phase;
  SymbolRecallPuzzle get puzzle => deck.rounds[round];
  List<bool> get answers => List.unmodifiable(_answers);
  bool get allAnswered => _answers.length == puzzle.tray.length;
  RecallGlyph get current => puzzle.tray[_answers.length];
  int get hits => _hits;
  int get opportunities =>
      deck.rounds.fold(0, (sum, board) => sum + board.tray.length);
  int get roundHits => _answers.indexed
      .where(
        (entry) => entry.$2 == puzzle.target.contains(puzzle.tray[entry.$1]),
      )
      .length;

  @override
  bool canApply(String action) => switch (phase) {
    SymbolRecallPhase.study => action == hideAction,
    SymbolRecallPhase.review => action == advanceAction && !complete,
    SymbolRecallPhase.recall when action == undoAction => _answers.isNotEmpty,
    SymbolRecallPhase.recall when action == gradeAction => allAnswered,
    SymbolRecallPhase.recall =>
      !allAnswered && (action == 'y' || action == 'n'),
  };

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case hideAction:
        _phase = SymbolRecallPhase.recall;
      case undoAction:
        _answers.removeLast();
      case gradeAction:
        _hits += roundHits;
        _phase = SymbolRecallPhase.review;
      case advanceAction:
        _answers.clear();
        _round++;
        _phase = SymbolRecallPhase.study;
      default:
        _answers.add(action == 'y');
    }
    return true;
  }
}
