import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

enum AttentionSwitchTier {
  starter(8, 6, 2, 3, 4800),
  standard(12, 8, 1, 3, 3900),
  advanced(16, 9, 1, 2, 3100);

  const AttentionSwitchTier(
    this.rounds,
    this.maxDots,
    this.minGap,
    this.maxGap,
    this.responseMs,
  );

  final int rounds;
  final int maxDots;
  final int minGap;
  final int maxGap;
  final int responseMs;
}

enum AttentionSwitchMode { untimed, timed }

enum AttentionTask { arrow, dots }

enum AttentionSide {
  left('L'),
  right('R');

  const AttentionSide(this.action);
  final String action;

  AttentionSide get opposite => this == left ? right : left;
}

final class AttentionTrial {
  const AttentionTrial({
    required this.task,
    required this.arrow,
    required this.leftDots,
    required this.rightDots,
    required this.responseMs,
  });

  final AttentionTask task;
  final AttentionSide arrow;
  final int leftDots;
  final int rightDots;
  final int responseMs;

  AttentionSide get larger =>
      leftDots > rightDots ? AttentionSide.left : AttentionSide.right;
  AttentionSide get answer => task == AttentionTask.arrow ? arrow : larger;
  bool get conflicting => arrow != larger;
}

final class AttentionSwitchDeck {
  AttentionSwitchDeck({required int seed, required AttentionSwitchTier tier})
    : trials = _generate(seed, tier);

  AttentionSwitchDeck.practice()
    : trials = const [
        AttentionTrial(
          task: AttentionTask.arrow,
          arrow: AttentionSide.left,
          leftDots: 2,
          rightDots: 5,
          responseMs: 4800,
        ),
        AttentionTrial(
          task: AttentionTask.dots,
          arrow: AttentionSide.left,
          leftDots: 3,
          rightDots: 6,
          responseMs: 4800,
        ),
      ];

  static const gameId = 'ATT15';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final List<AttentionTrial> trials;

  static List<AttentionTrial> _generate(int seed, AttentionSwitchTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final first = random.next(AttentionTask.values.length);
    final perTask = tier.rounds ~/ 2;
    final slots = <AttentionTask, List<(AttentionSide, bool)>>{};
    for (final task in AttentionTask.values) {
      final base = <(AttentionSide, bool)>[
        for (var repetition = 0; repetition < perTask ~/ 4; repetition++)
          for (final side in AttentionSide.values) ...[
            (side, true),
            (side, false),
          ],
        if (perTask % 4 != 0) ...[
          (AttentionSide.left, task.index == first),
          (AttentionSide.right, task.index != first),
        ],
      ];
      random.shuffle(base);
      slots[task] = base;
    }
    return List.unmodifiable([
      for (var round = 0; round < tier.rounds; round++)
        _trial(
          random,
          tier,
          AttentionTask.values[(first + round) % 2],
          slots[AttentionTask.values[(first + round) % 2]]![round ~/ 2],
        ),
    ]);
  }

  static AttentionTrial _trial(
    SeededRandom random,
    AttentionSwitchTier tier,
    AttentionTask task,
    (AttentionSide side, bool conflicting) selection,
  ) {
    final (side, conflict) = selection;
    final other = conflict ? side.opposite : side;
    final arrow = task == AttentionTask.arrow ? side : other;
    final largest = task == AttentionTask.dots ? side : other;
    final gap = tier.minGap + random.next(tier.maxGap - tier.minGap + 1);
    final low = 2 + random.next(tier.maxDots - gap - 1);
    return AttentionTrial(
      task: task,
      arrow: arrow,
      leftDots: largest == AttentionSide.left ? low + gap : low,
      rightDots: largest == AttentionSide.right ? low + gap : low,
      responseMs: tier.responseMs,
    );
  }
}

final class AttentionSwitchRun implements RoundRun {
  AttentionSwitchRun(this.deck, this.mode);

  static const scoreVersion = 1;
  static const showAction = '!';
  static const timeoutAction = '~';
  static const advanceAction = ChoiceRun.advanceAction;

  final AttentionSwitchDeck deck;
  final AttentionSwitchMode mode;
  var _round = 0;
  var _arrowHits = 0;
  var _dotHits = 0;
  var _conflictHits = 0;
  var _timeouts = 0;
  var _shown = false;
  String? _response;
  int activeMs = 0;
  int shownAt = 0;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.trials.length;
  @override
  bool get reviewing => _response != null;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct => reviewing && _response == cue.answer.action;
  @override
  int get points => (100 * (arrowHits + dotHits) / roundCount).round();

  AttentionTrial get cue => deck.trials[round];
  bool get showing => _shown && !reviewing;
  bool get timed => mode == AttentionSwitchMode.timed;
  bool get timedOut => _response == timeoutAction;
  AttentionSide? get chosen => AttentionSide.values
      .where((side) => side.action == _response)
      .firstOrNull;
  int get arrowHits => _arrowHits;
  int get dotHits => _dotHits;
  int get conflictHits => _conflictHits;
  int get timeouts => _timeouts;
  int get remainingMs =>
      (shownAt + cue.responseMs - activeMs).clamp(0, cue.responseMs);

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (!showing) return action == showAction;
    if (action == timeoutAction) return timed;
    return AttentionSide.values.any((side) => side.action == action);
  }

  bool applyAt(String action, int measuredMs) {
    if (measuredMs < activeMs || !canApply(action)) return false;
    if (timed && showing) {
      final expired = measuredMs >= shownAt + cue.responseMs;
      if (expired != (action == timeoutAction)) return false;
    }
    activeMs = measuredMs;
    return apply(action);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case showAction:
        _shown = true;
        shownAt = activeMs;
      case advanceAction:
        _round++;
        _shown = false;
        _response = null;
      case timeoutAction:
        _response = action;
        _timeouts++;
      default:
        _response = action;
        if (correct) {
          if (cue.task == AttentionTask.arrow) {
            _arrowHits++;
          } else {
            _dotHits++;
          }
          if (cue.conflicting) _conflictHits++;
        }
    }
    return true;
  }
}
