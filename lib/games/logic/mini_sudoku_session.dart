import '../framework/active_training_clock.dart';
import '../framework/reference_session.dart';
import 'mini_sudoku_rules.dart';

abstract interface class SudokuSessionStore {
  Future<SudokuSession?> activeSudoku();
  Future<SudokuSession?> latestSudoku();
  Future<SudokuSession> startSudoku({
    required int seed,
    required SudokuSize size,
  });
  Future<SudokuSession> saveSudoku(
    SudokuSession previous,
    SudokuMove move, {
    required int activeMs,
  });
  Future<SudokuSession> saveSudokuTime(SudokuSession previous, int activeMs);
  Future<void> discardSudoku(SudokuSession session);
}

final class SudokuSessionConflict implements Exception {
  const SudokuSessionConflict();
}

enum SudokuMoveKind { place, note, hint }

final class SudokuMove {
  const SudokuMove(this.kind, this.cell, this.digit);
  const SudokuMove.hint(this.cell) : kind = SudokuMoveKind.hint, digit = 0;

  final SudokuMoveKind kind;
  final int cell;
  final int digit;

  bool apply(SudokuRun run) => switch (kind) {
    SudokuMoveKind.place => run.place(cell, digit),
    SudokuMoveKind.note => run.toggleNote(cell, digit),
    SudokuMoveKind.hint => digit == 0 && run.hint(cell),
  };

  String encode() => [
    kind.index.toString(),
    cell.toRadixString(36).padLeft(2, '0'),
    digit.toString(),
  ].join();

  static SudokuMove decode(String code) {
    if (code.length != 4) throw const FormatException('Invalid Sudoku move.');
    final kind = int.tryParse(code[0]);
    final cell = int.tryParse(code.substring(1, 3), radix: 36);
    final digit = int.tryParse(code[3]);
    if (kind == null ||
        kind < 0 ||
        kind >= SudokuMoveKind.values.length ||
        cell == null ||
        cell < 0 ||
        digit == null) {
      throw const FormatException('Invalid Sudoku move.');
    }
    final move = SudokuMove(SudokuMoveKind.values[kind], cell, digit);
    if (move.encode() != code) {
      throw const FormatException('Invalid Sudoku move.');
    }
    return move;
  }
}

final class SudokuSession
    implements
        OrderedReferenceSession<SudokuSession>,
        MeasuredReferenceSession {
  SudokuSession({
    required String id,
    required int seed,
    required SudokuSize size,
    required String actions,
    required int activeMs,
    int? completedMs,
  }) : this._(id, seed, size, actions, activeMs, completedMs, null);

  SudokuSession._(
    this.id,
    this.seed,
    this.size,
    this.actions,
    this.activeMs,
    this.completedMs,
    this._cachedPuzzle,
  ) {
    final completed = completedMs;
    if (!_validId.hasMatch(id) ||
        seed < 1 ||
        seed > SudokuPuzzle.maxSeed ||
        actions.length % _moveLength != 0 ||
        revision > maxMoves ||
        activeMs < 0 ||
        activeMs > ActiveTrainingClock.maxMilliseconds ||
        (completed != null && (completed < 0 || completed > 253402300799999)) ||
        replay().complete != (completed != null)) {
      throw const FormatException('Invalid Mini Sudoku checkpoint.');
    }
  }

  static const _moveLength = 4;
  static const maxMoves = 900;
  static final _validId = RegExp(r'^[0-9a-f]{32}$');
  static const _fields = {
    'game',
    'id',
    'seed',
    'tier',
    'actions',
    'revision',
    'generatorVersion',
    'scoreVersion',
    'activeMs',
    'completedMs',
  };

  factory SudokuSession.decode(Map<String, dynamic> row) {
    final id = row['id'];
    final seed = row['seed'];
    final size = SudokuSize.values
        .where((size) => size.tier == row['tier'])
        .firstOrNull;
    final actions = row['actions'];
    final time = row['activeMs'];
    final completion = row['completedMs'];
    if (row.length != _fields.length ||
        !_fields.every(row.containsKey) ||
        row['game'] != SudokuPuzzle.gameId ||
        row['generatorVersion'] != SudokuPuzzle.generatorVersion ||
        row['scoreVersion'] != SudokuRun.scoreVersion ||
        id is! String ||
        seed is! int ||
        size == null ||
        actions is! String ||
        row['revision'] is! int ||
        row['revision'] != actions.length ~/ _moveLength ||
        time is! int ||
        (completion != null && completion is! int)) {
      throw const FormatException('Unsupported Mini Sudoku checkpoint.');
    }
    return SudokuSession(
      id: id,
      seed: seed,
      size: size,
      actions: actions,
      activeMs: time,
      completedMs: completion as int?,
    );
  }

  @override
  final String id;
  final int seed;
  final SudokuSize size;
  final String actions;
  @override
  final int activeMs;
  @override
  final int? completedMs;
  final SudokuPuzzle? _cachedPuzzle;
  late final SudokuPuzzle _puzzle =
      _cachedPuzzle ?? SudokuPuzzle(seed: seed, size: size);

  @override
  int get revision => actions.length ~/ _moveLength;
  bool get canEdit => completedMs == null && revision < maxMoves;

  SudokuRun replay() {
    final run = SudokuRun(_puzzle);
    for (var index = 0; index < actions.length; index += _moveLength) {
      if (!SudokuMove.decode(
        actions.substring(index, index + _moveLength),
      ).apply(run)) {
        throw const FormatException('Invalid Mini Sudoku move history.');
      }
    }
    return run;
  }

  SudokuSession advance(SudokuMove move, int at, int elapsed) {
    final run = replay();
    if (!canEdit || !move.apply(run)) throw const SudokuSessionConflict();
    return SudokuSession._(
      id,
      seed,
      size,
      actions + move.encode(),
      _checked(elapsed),
      run.complete ? at : null,
      _puzzle,
    );
  }

  SudokuSession withActiveTime(int elapsed) => SudokuSession._(
    id,
    seed,
    size,
    actions,
    _checked(elapsed),
    null,
    _puzzle,
  );

  int _checked(int elapsed) {
    if (completedMs != null || elapsed < activeMs) {
      throw const SudokuSessionConflict();
    }
    return elapsed;
  }

  @override
  bool isPrefixOf(SudokuSession other) =>
      id == other.id &&
      seed == other.seed &&
      size == other.size &&
      other.actions.startsWith(actions);

  @override
  Map<String, Object?> toRow() => {
    'game': SudokuPuzzle.gameId,
    'id': id,
    'seed': seed,
    'tier': size.tier,
    'actions': actions,
    'revision': revision,
    'generatorVersion': SudokuPuzzle.generatorVersion,
    'scoreVersion': SudokuRun.scoreVersion,
    'completedMs': completedMs,
    'activeMs': activeMs,
  };
}
