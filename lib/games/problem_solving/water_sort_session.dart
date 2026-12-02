import '../framework/active_training_clock.dart';
import '../framework/reference_session.dart';
import 'water_sort_rules.dart';

abstract interface class WaterSessionStore {
  Future<WaterSession?> activeWater();
  Future<WaterSession?> latestWaterResult();
  Future<WaterSession> startWater({
    required int seed,
    required WaterTier tier,
    bool measureActiveTime = false,
  });
  Future<WaterSession> saveWater(
    WaterSession previous,
    WaterAction action, {
    int? activeMs,
  });
  Future<WaterSession> saveWaterActiveTime(WaterSession previous, int activeMs);
  Future<void> discardWater(WaterSession session);
}

final class WaterSessionConflict implements Exception {
  const WaterSessionConflict();
}

sealed class WaterAction {
  const WaterAction();
  const factory WaterAction.pour(WaterMove move) = WaterPour;
  const factory WaterAction.undo() = WaterUndo;
  const factory WaterAction.restart() = WaterRestart;
}

final class WaterPour extends WaterAction {
  const WaterPour(this.move);
  final WaterMove move;
}

final class WaterUndo extends WaterAction {
  const WaterUndo();
}

final class WaterRestart extends WaterAction {
  const WaterRestart();
}

final class WaterSession
    implements OrderedReferenceSession<WaterSession>, MeasuredReferenceSession {
  WaterSession._({
    required this.id,
    required this.seed,
    required this.tier,
    required this.baseRevision,
    required this.history,
    required this.completedMs,
    required this.activeMs,
    required this._run,
  });

  factory WaterSession.start({
    required String id,
    required int seed,
    required WaterTier tier,
    bool measureActiveTime = false,
  }) {
    if (!_id.hasMatch(id)) {
      throw const FormatException('Invalid Water Sort identifier.');
    }
    final puzzle = WaterPuzzle.generate(seed: seed, tier: tier);
    return WaterSession._(
      id: id,
      seed: seed,
      tier: tier,
      baseRevision: 0,
      history: '',
      completedMs: null,
      activeMs: measureActiveTime ? 0 : null,
      run: WaterRun(puzzle),
    );
  }

  static final _id = RegExp(r'^[0-9a-f]{32}$');
  static const _fields = {
    'game',
    'id',
    'seed',
    'tier',
    'revision',
    'baseRevision',
    'generatorVersion',
    'scoreVersion',
    'history',
    'completedMs',
  };
  static const maxHistory = 3000;
  static const _alphabet =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz';
  static const _undo = '~';

  factory WaterSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final tier = WaterTier.values
        .where((tier) => tier.name == row['tier'])
        .firstOrNull;
    final base = row['baseRevision'];
    final history = row['history'];
    final completion = row['completedMs'];
    final hasActiveTime = row.containsKey('activeMs');
    final activeMs = row['activeMs'];
    if (row.length != _fields.length + (hasActiveTime ? 1 : 0) ||
        !_fields.every(row.containsKey) ||
        (hasActiveTime &&
            (activeMs is! int ||
                activeMs < 0 ||
                activeMs > ActiveTrainingClock.maxMilliseconds)) ||
        row['game'] != WaterPuzzle.gameId ||
        row['generatorVersion'] != WaterPuzzle.generatorVersion ||
        row['scoreVersion'] != WaterRun.scoreVersion ||
        id is! String ||
        !_id.hasMatch(id) ||
        seed is! int ||
        seed < 1 ||
        seed > WaterPuzzle.maxSeed ||
        tier == null ||
        history is! String ||
        history.length > maxHistory ||
        base is! int ||
        base < 0 ||
        base + history.length > 2147483647 ||
        row['revision'] != base + history.length ||
        (completion != null &&
            (completion is! int ||
                completion < 0 ||
                completion > 253402300799999))) {
      throw const FormatException('Invalid Water Sort snapshot.');
    }
    final run = WaterRun(WaterPuzzle.generate(seed: seed, tier: tier));
    final tubeCount = run.board.tubes.length;
    for (var index = 0; index < history.length; index++) {
      final op = history[index];
      final encoded = _alphabet.indexOf(op);
      final legal = op == _undo
          ? run.undo()
          : encoded >= 0 &&
                encoded < tubeCount * tubeCount &&
                run.pour((from: encoded ~/ tubeCount, to: encoded % tubeCount));
      if (!legal) throw const FormatException('Illegal Water Sort history.');
    }
    if (run.board.solved != (completion != null)) {
      throw const FormatException('Inconsistent Water Sort completion.');
    }
    return WaterSession._(
      id: id,
      seed: seed,
      tier: tier,
      baseRevision: base,
      history: history,
      completedMs: completion as int?,
      activeMs: activeMs as int?,
      run: run,
    );
  }

  @override
  final String id;
  final int seed;
  final WaterTier tier;
  final int baseRevision;
  final String history;
  @override
  final int? completedMs;
  @override
  final int? activeMs;
  final WaterRun _run;

  @override
  int get revision => baseRevision + history.length;
  bool get hasRoom => history.length < maxHistory;

  WaterRun replay() => WaterRun.copy(_run);

  WaterSession advance(WaterAction action, int nowMs, {int? measuredMs}) {
    if (completedMs != null || revision >= 2147483647) {
      throw const WaterSessionConflict();
    }
    final time = measuredMs == null ? activeMs : _checkedTime(measuredMs);
    if (action is WaterRestart) {
      return WaterSession._(
        id: id,
        seed: seed,
        tier: tier,
        baseRevision: revision + 1,
        history: '',
        completedMs: null,
        activeMs: time,
        run: WaterRun(_run.puzzle),
      );
    }
    if (!hasRoom) throw const FormatException('Water Sort history is full.');
    final run = replay();
    String command;
    if (action case WaterPour(:final move)) {
      if (!run.pour(move)) {
        throw const FormatException('Illegal Water Sort move.');
      }
      command = _alphabet[move.from * run.board.tubes.length + move.to];
    } else {
      if (!run.undo()) throw const FormatException('Illegal Water Sort undo.');
      command = _undo;
    }
    return WaterSession._(
      id: id,
      seed: seed,
      tier: tier,
      baseRevision: baseRevision,
      history: '$history$command',
      completedMs: run.board.solved ? nowMs : null,
      activeMs: time,
      run: run,
    );
  }

  WaterSession withActiveTime(int measuredMs) {
    if (completedMs != null) throw const WaterSessionConflict();
    return WaterSession._(
      id: id,
      seed: seed,
      tier: tier,
      baseRevision: baseRevision,
      history: history,
      completedMs: null,
      activeMs: _checkedTime(measuredMs),
      run: _run,
    );
  }

  int _checkedTime(int measuredMs) {
    final baseline = activeMs;
    if (baseline == null ||
        measuredMs < baseline ||
        measuredMs > ActiveTrainingClock.maxMilliseconds) {
      throw const WaterSessionConflict();
    }
    return measuredMs;
  }

  @override
  bool isPrefixOf(WaterSession other) =>
      id == other.id &&
      seed == other.seed &&
      tier == other.tier &&
      (revision == 0 ||
          (baseRevision == other.baseRevision &&
              other.history.startsWith(history)));

  @override
  Map<String, Object?> toRow() => {
    'game': WaterPuzzle.gameId,
    'id': id,
    'seed': seed,
    'tier': tier.name,
    'revision': revision,
    'baseRevision': baseRevision,
    'generatorVersion': WaterPuzzle.generatorVersion,
    'scoreVersion': WaterRun.scoreVersion,
    'history': history,
    'completedMs': completedMs,
    'activeMs': ?activeMs,
  };
}
