import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

/// Drum Beat: a rhythm plays on eight steps; tap the drum on every lit
/// note as the beat reaches it. Each tap is scored by how close it lands.
enum DrumBeatTier {
  starter(3, 600, 4),
  standard(4, 450, 5),
  advanced(5, 350, 6);

  const DrumBeatTier(this.rounds, this.stepMs, this.notes);

  final int rounds;

  /// Time between steps.
  final int stepMs;

  /// Notes in each eight-step pattern.
  final int notes;
}

final class DrumPattern {
  DrumPattern._(List<int> notes, this.stepMs)
    : notes = List.unmodifiable(notes);

  /// Steps (0..7) that carry a note, in order.
  final List<int> notes;
  final int stepMs;

  static const steps = 8;
}

final class DrumBeatDeck {
  DrumBeatDeck({required int seed, required this.tier})
    : patterns = _generate(seed, tier);

  DrumBeatDeck.practice()
    : tier = DrumBeatTier.starter,
      patterns = List.unmodifiable([
        DrumPattern._(const [0, 2, 4, 6], 600),
      ]);

  static const gameId = 'PAT16';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;

  final DrumBeatTier tier;
  final List<DrumPattern> patterns;

  static List<DrumPattern> _generate(int seed, DrumBeatTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var i = 0; i < tier.rounds; i++)
        () {
          // Step 0 always sounds so the pattern has a clear start.
          final rest = List.generate(7, (k) => k + 1);
          random.shuffle(rest);
          final notes = [0, ...rest.take(tier.notes - 1)]..sort();
          return DrumPattern._(notes, tier.stepMs);
        }(),
    ]);
  }
}

/// One action per note: [offsetAction] for a tap landing that many
/// milliseconds from the beat (kept within ±250 in 10 ms steps), or
/// [missAction]. [advanceAction] moves on after a pattern.
final class DrumBeatRun implements RoundRun {
  DrumBeatRun(this.deck);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static const missAction = '!';
  static const window = 250;

  /// 'A' is -250 ms, 'Z' is 0 ms, 'y' is +250 ms.
  static String offsetAction(int ms) {
    final bucket = ((ms.clamp(-window, window)) / 10).round() + 25;
    return String.fromCharCode(bucket < 26 ? 65 + bucket : 97 + bucket - 26);
  }

  static int? offsetOf(String action) {
    final c = action.codeUnitAt(0);
    final bucket = c >= 65 && c <= 90
        ? c - 65
        : c >= 97 && c <= 121
        ? c - 97 + 26
        : null;
    return bucket == null ? null : (bucket - 25) * 10;
  }

  /// A tap within 50 ms counts fully, fading to nothing at 250 ms.
  static double accuracy(int? offset) {
    if (offset == null) return 0;
    final d = offset.abs();
    if (d <= 50) return 1;
    return (1 - (d - 50) / 200).clamp(0, 1).toDouble();
  }

  final DrumBeatDeck deck;
  final _offsets = <List<int?>>[];
  var _round = 0;

  DrumPattern get pattern => deck.patterns[_round];
  List<int?> get offsets =>
      List.unmodifiable(_round < _offsets.length ? _offsets[_round] : const []);
  double get roundAccuracy => offsets.isEmpty
      ? 0
      : offsets.map(accuracy).reduce((a, b) => a + b) / pattern.notes.length;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.patterns.length;
  @override
  bool get reviewing => offsets.length == pattern.notes.length;
  @override
  bool get correct => reviewing && roundAccuracy >= .75;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points {
    var sum = 0.0, notes = 0;
    for (var i = 0; i < deck.patterns.length; i++) {
      notes += deck.patterns[i].notes.length;
      if (i < _offsets.length) {
        sum += _offsets[i].map(accuracy).fold(0.0, (a, b) => a + b);
      }
    }
    return (100 * sum / notes).round();
  }

  @override
  bool canApply(String action) {
    if (action.length != 1) return false;
    if (action == advanceAction) return reviewing && !complete;
    if (reviewing) return false;
    return action == missAction || offsetOf(action) != null;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    if (action == advanceAction) {
      _round++;
      return true;
    }
    while (_offsets.length <= _round) {
      _offsets.add([]);
    }
    _offsets[_round].add(action == missAction ? null : offsetOf(action));
    return true;
  }
}

const drumBeatScoreVersion = DrumBeatRun.scoreVersion;
