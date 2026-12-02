import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import '../memory/memory_matrix_rules.dart';

enum SelectiveAttentionTier {
  starter(12, 6, 3, 2, 4600),
  standard(16, 7, 4, 3, 3850),
  advanced(20, 8, 4, 4, 3200);

  const SelectiveAttentionTier(
    this.rounds,
    this.targets,
    this.shapes,
    this.textures,
    this.windowMs,
  );

  final int rounds;
  final int targets;
  final int shapes;
  final int textures;
  final int windowMs;
}

enum SelectiveAttentionMode { untimed, timed }

typedef SelectiveStimulus = ({MatrixTile tile, int durationMs});

final class SelectiveAttentionDeck {
  factory SelectiveAttentionDeck({
    required int seed,
    required SelectiveAttentionTier tier,
  }) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final target = (
      shape: MatrixShape.values[random.next(tier.shapes)],
      texture: MatrixTexture.values[random.next(tier.textures)],
    );
    final alternatives = <MatrixTile>[];
    final shapes = MatrixShape.values
        .take(tier.shapes)
        .where((shape) => shape != target.shape)
        .toList();
    final textures = MatrixTexture.values
        .take(tier.textures)
        .where((texture) => texture != target.texture)
        .toList();
    final types = [1, 2, 3];
    while (alternatives.length < tier.rounds - tier.targets) {
      random.shuffle(types);
      for (final kind in types) {
        alternatives.add((
          shape: kind & 1 == 0
              ? target.shape
              : shapes[random.next(shapes.length)],
          texture: kind & 2 == 0
              ? target.texture
              : textures[random.next(textures.length)],
        ));
      }
    }
    final schedule = _schedule(
      random,
      tier.targets,
      tier.rounds - tier.targets,
    );
    var other = 0;
    return SelectiveAttentionDeck._(tier, target, [
      for (final valid in schedule)
        (
          tile: valid ? target : alternatives[other++],
          durationMs: tier.windowMs + 140 * (random.next(5) - 2),
        ),
    ]);
  }

  SelectiveAttentionDeck.practice()
    : this._(
        SelectiveAttentionTier.starter,
        const (shape: MatrixShape.triangle, texture: MatrixTexture.stripes),
        const [
          (
            tile: (shape: MatrixShape.triangle, texture: MatrixTexture.stripes),
            durationMs: 4600,
          ),
          (
            tile: (shape: MatrixShape.triangle, texture: MatrixTexture.outline),
            durationMs: 4600,
          ),
          (
            tile: (shape: MatrixShape.circle, texture: MatrixTexture.stripes),
            durationMs: 4600,
          ),
          (
            tile: (shape: MatrixShape.triangle, texture: MatrixTexture.stripes),
            durationMs: 4600,
          ),
        ],
      );

  SelectiveAttentionDeck._(
    this.tier,
    this.target,
    Iterable<SelectiveStimulus> stimuli,
  ) : stimuli = List.unmodifiable(stimuli);

  static const gameId = 'ATT10';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;
  static const maxStreak = 3;

  final SelectiveAttentionTier tier;
  final MatrixTile target;
  final List<SelectiveStimulus> stimuli;
  int get targetCount => stimuli.where((item) => item.tile == target).length;

  static List<bool> _schedule(SeededRandom random, int targets, int others) {
    final schedule = <bool>[];
    bool? previous;
    var streak = 0;
    for (; targets + others > 0;) {
      final targetStreak = previous == true ? streak + 1 : 1;
      final otherStreak = previous == false ? streak + 1 : 1;
      final canTarget = _fits(targets - 1, others, targetStreak);
      final canOther = _fits(others - 1, targets, otherStreak);
      final valid =
          canTarget && (!canOther || random.next(targets + others) < targets);
      if (valid) {
        targets--;
        streak = targetStreak;
      } else {
        others--;
        streak = otherStreak;
      }
      schedule.add(valid);
      previous = valid;
    }
    return schedule;
  }

  static bool _fits(int same, int opposite, int streak) =>
      same >= 0 &&
      streak <= maxStreak &&
      same <= maxStreak - streak + opposite * maxStreak &&
      opposite <= (same + 1) * maxStreak;
}

final class SelectiveAttentionRun implements RoundRun {
  SelectiveAttentionRun(this.deck, this.mode);

  static const scoreVersion = 1;
  static const showAction = '!';
  static const respondAction = '+';
  static const passAction = '~';
  static const advanceAction = ChoiceRun.advanceAction;

  final SelectiveAttentionDeck deck;
  final SelectiveAttentionMode mode;
  var _round = 0;
  var _hits = 0;
  var _withheld = 0;
  var _responded = 0;
  var _showing = false;
  String? _answer;
  int activeMs = 0;
  int shownAt = 0;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.stimuli.length;
  @override
  bool get reviewing => _answer != null;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct => reviewing && ((pressed && valid) || (!pressed && !valid));
  @override
  int get points =>
      (50 * (hits / targetCount + withheld / (roundCount - targetCount)))
          .round();

  SelectiveStimulus get stimulus => deck.stimuli[round];
  bool get valid => stimulus.tile == deck.target;
  bool get pressed => _answer == respondAction;
  bool get showing => _showing && !reviewing;
  bool get timed => mode == SelectiveAttentionMode.timed;
  int get hits => _hits;
  int get withheld => _withheld;
  int get falseAlarms => _responded - _hits;
  int get targetCount => deck.targetCount;
  int get remainingMs =>
      (shownAt + stimulus.durationMs - activeMs).clamp(0, stimulus.durationMs);

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (!showing) return action == showAction;
    return action == respondAction || action == passAction;
  }

  bool applyAt(String action, int measuredMs) {
    if (measuredMs < activeMs || !canApply(action)) return false;
    if (timed && showing) {
      final expired = measuredMs >= shownAt + stimulus.durationMs;
      if (expired != (action == passAction)) return false;
    }
    activeMs = measuredMs;
    return apply(action);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case showAction:
        shownAt = activeMs;
        _showing = true;
      case advanceAction:
        _round++;
        _showing = false;
        _answer = null;
      case respondAction:
        _answer = action;
        _responded++;
        if (valid) _hits++;
      case passAction:
        _answer = action;
        if (!valid) _withheld++;
    }
    return true;
  }
}
