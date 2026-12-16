import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';

/// Mate in One: white to move; find the single move that checkmates.
/// Positions use kings, queens, rooks, bishops and knights only (no pawns,
/// castling or en passant), and each has exactly one mating move. The
/// Advanced tier is mate in two: one key move, a fixed black reply, then
/// any mating move.
enum MateInOneTier {
  starter(4, 1, 0),
  standard(5, 2, 1),
  advanced(5, 2, 1);

  const MateInOneTier(this.rounds, this.whiteExtras, this.blackExtras);

  final int rounds;

  /// Advanced positions are mate in two.
  bool get twoMoves => this == advanced;

  /// White pieces besides the king (one of them a queen or rook).
  final int whiteExtras;

  /// Black pieces besides the king.
  final int blackExtras;
}

enum PieceKind { king, queen, rook, bishop, knight }

typedef Piece = ({PieceKind kind, bool white});

typedef ChessMove = ({int from, int to});

/// A position as a map from square (0 = a8, 63 = h1) to piece.
final class ChessPosition {
  ChessPosition(Map<int, Piece> pieces) : pieces = Map.unmodifiable(pieces);

  final Map<int, Piece> pieces;

  static int file(int sq) => sq % 8;
  static int rank(int sq) => sq ~/ 8;

  int king(bool white) => pieces.entries
      .firstWhere(
        (e) => e.value.kind == PieceKind.king && e.value.white == white,
      )
      .key;

  static const _rookDirs = [(0, 1), (0, -1), (1, 0), (-1, 0)];
  static const _bishopDirs = [(1, 1), (1, -1), (-1, 1), (-1, -1)];
  static const _knight = [
    (1, 2),
    (2, 1),
    (2, -1),
    (1, -2),
    (-1, -2),
    (-2, -1),
    (-2, 1),
    (-1, 2),
  ];

  /// Squares the piece on [sq] attacks or could move to (ignoring checks).
  List<int> reach(int sq) {
    final p = pieces[sq]!;
    final out = <int>[];
    final r0 = rank(sq), f0 = file(sq);
    void steps(List<(int, int)> dirs, {required bool slide}) {
      for (final (dr, df) in dirs) {
        var r = r0 + dr, f = f0 + df;
        while (r >= 0 && r < 8 && f >= 0 && f < 8) {
          final t = r * 8 + f;
          final other = pieces[t];
          if (other == null || other.white != p.white) out.add(t);
          if (other != null || !slide) break;
          r += dr;
          f += df;
        }
      }
    }

    switch (p.kind) {
      case PieceKind.king:
        steps([..._rookDirs, ..._bishopDirs], slide: false);
      case PieceKind.queen:
        steps([..._rookDirs, ..._bishopDirs], slide: true);
      case PieceKind.rook:
        steps(_rookDirs, slide: true);
      case PieceKind.bishop:
        steps(_bishopDirs, slide: true);
      case PieceKind.knight:
        steps(_knight, slide: false);
    }
    return out;
  }

  /// Whether a piece of [byWhite] attacks [sq].
  bool attacked(int sq, {required bool byWhite}) {
    for (final MapEntry(key: from, value: p) in pieces.entries) {
      if (p.white != byWhite) continue;
      if (_attacks(from, sq)) return true;
    }
    return false;
  }

  bool _attacks(int from, int sq) {
    final p = pieces[from]!;
    final dr = rank(sq) - rank(from), df = file(sq) - file(from);
    switch (p.kind) {
      case PieceKind.king:
        return dr.abs() <= 1 && df.abs() <= 1 && (dr != 0 || df != 0);
      case PieceKind.knight:
        return (dr.abs() == 1 && df.abs() == 2) ||
            (dr.abs() == 2 && df.abs() == 1);
      case PieceKind.rook:
      case PieceKind.bishop:
      case PieceKind.queen:
        final straight = dr == 0 || df == 0;
        final diagonal = dr.abs() == df.abs();
        if ((dr == 0 && df == 0) ||
            (p.kind == PieceKind.rook && !straight) ||
            (p.kind == PieceKind.bishop && !diagonal) ||
            (!straight && !diagonal)) {
          return false;
        }
        final sr = dr.sign, sf = df.sign;
        var r = rank(from) + sr, f = file(from) + sf;
        while (r * 8 + f != sq) {
          if (pieces.containsKey(r * 8 + f)) return false;
          r += sr;
          f += sf;
        }
        return true;
    }
  }

  ChessPosition play(ChessMove m) {
    final next = {...pieces};
    next[m.to] = next.remove(m.from)!;
    return ChessPosition(next);
  }

  bool inCheck(bool white) => attacked(king(white), byWhite: !white);

  List<ChessMove> legalMoves(bool white) => [
    for (final MapEntry(key: from, value: p) in pieces.entries)
      if (p.white == white)
        for (final to in reach(from))
          if (pieces[to]?.kind != PieceKind.king &&
              !play((from: from, to: to)).inCheck(white))
            (from: from, to: to),
  ];

  bool mated(bool white) => inCheck(white) && legalMoves(white).isEmpty;

  /// White first moves that force mate next move whatever black replies
  /// (black must have a reply; immediate mates are excluded).
  List<ChessMove> mateInTwoKeys() => [
    for (final m in legalMoves(true))
      if (() {
        final after = play(m);
        if (after.mated(false)) return false;
        final replies = after.legalMoves(false);
        if (replies.isEmpty) return false;
        return replies.every((r) => after.play(r).matingMoves().isNotEmpty);
      }())
        m,
  ];

  /// White moves that checkmate black.
  List<ChessMove> matingMoves() => [
    for (final m in legalMoves(true))
      if (play(m).mated(false)) m,
  ];
}

final class MateInOneDeck {
  MateInOneDeck({required int seed, required this.tier})
    : positions = _cached(seed, tier);

  MateInOneDeck.practice()
    : tier = MateInOneTier.starter,
      positions = List.unmodifiable([
        // Back-rank mate: Ra1-a8 with the black king boxed in on g8.
        ChessPosition({
          6: (kind: PieceKind.king, white: false),
          22: (kind: PieceKind.king, white: true),
          56: (kind: PieceKind.rook, white: true),
        }),
      ]);

  static const gameId = 'LOG29';
  static const generatorVersion = 2;
  static const maxSeed = SeededRandom.maxSeed;

  final MateInOneTier tier;
  final List<ChessPosition> positions;

  static final _cache = <(int, MateInOneTier), List<ChessPosition>>{};

  static List<ChessPosition> _cached(int seed, MateInOneTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final key = (seed, tier);
    final hit = _cache.remove(key) ?? _generate(seed, tier);
    _cache[key] = hit;
    if (_cache.length > 6) _cache.remove(_cache.keys.first);
    return hit;
  }

  static List<ChessPosition> _generate(int seed, MateInOneTier tier) {
    final random = SeededRandom(seed);
    return List.unmodifiable([
      for (var i = 0; i < tier.rounds; i++) _make(random, tier),
    ]);
  }

  static const _extras = [
    PieceKind.queen,
    PieceKind.rook,
    PieceKind.bishop,
    PieceKind.knight,
  ];

  /// Random legal positions with the black king near an edge, kept when
  /// white has exactly one mating move.
  static ChessPosition _make(SeededRandom random, MateInOneTier tier) {
    while (true) {
      final pieces = <int, Piece>{};
      int free() {
        while (true) {
          final sq = random.next(64);
          if (!pieces.containsKey(sq)) return sq;
        }
      }

      // Black king on the edge ranks or files makes mates likelier.
      final edge = random.next(4);
      final along = random.next(8);
      final bk = switch (edge) {
        0 => along,
        1 => 56 + along,
        2 => along * 8,
        _ => along * 8 + 7,
      };
      pieces[bk] = (kind: PieceKind.king, white: false);
      pieces[free()] = (kind: PieceKind.king, white: true);
      pieces[free()] = (
        kind: random.next(2) == 0 ? PieceKind.queen : PieceKind.rook,
        white: true,
      );
      for (var i = 1; i < tier.whiteExtras; i++) {
        pieces[free()] = (kind: _extras[random.next(4)], white: true);
      }
      for (var i = 0; i < tier.blackExtras; i++) {
        pieces[free()] = (kind: _extras[1 + random.next(3)], white: false);
      }
      final position = ChessPosition(pieces);
      final wk = position.king(true);
      final kingsApart =
          (ChessPosition.rank(wk) - ChessPosition.rank(bk)).abs() > 1 ||
          (ChessPosition.file(wk) - ChessPosition.file(bk)).abs() > 1;
      if (!kingsApart || position.inCheck(false) || position.inCheck(true)) {
        continue;
      }
      final mates = position.matingMoves();
      if (tier.twoMoves) {
        if (mates.isEmpty && position.mateInTwoKeys().length == 1) {
          return position;
        }
      } else if (mates.length == 1) {
        return position;
      }
    }
  }
}

/// Single-character actions: a square character ('0' is a8) first picks a
/// white piece, then its destination (graded at once); picking another
/// white piece switches the selection. [advanceAction] moves on. In mate in
/// two, the right key move plays black's first legal reply and the round
/// continues; a wrong key move ends the round.
final class MateInOneRun implements RoundRun {
  MateInOneRun(this.deck);

  static const scoreVersion = 1;
  static const advanceAction = ChoiceRun.advanceAction;
  static String squareAction(int sq) => String.fromCharCode(48 + sq);

  final MateInOneDeck deck;
  var _round = 0;
  var _correct = 0;
  int? _selected;
  ChessMove? _played;
  ChessPosition? _board;
  ChessMove? _reply;
  var _won = false;

  /// The board in play: the puzzle, or the position after black's reply.
  ChessPosition get position => _board ?? deck.positions[_round];

  /// Black's reply to the key move, once played (mate in two only).
  ChessMove? get reply => _reply;
  bool get awaitingKey => deck.tier.twoMoves && _reply == null;

  /// The key move before black's reply, otherwise a mating move.
  ChessMove get answer => awaitingKey
      ? position.mateInTwoKeys().single
      : position.matingMoves().first;
  int? get selected => _selected;
  ChessMove? get played => _played;
  int get totalCorrect => _correct;

  /// Destinations for the selected piece.
  List<int> get targets {
    final from = _selected;
    if (from == null) return const [];
    return [
      for (final m in position.legalMoves(true))
        if (m.from == from) m.to,
    ];
  }

  @override
  int get round => _round;
  @override
  int get roundCount => deck.positions.length;
  @override
  bool get reviewing => _played != null;
  @override
  bool get correct => _won;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => (100 * _correct / roundCount).round();

  @override
  bool canApply(String action) {
    if (action.length != 1) return false;
    if (action == advanceAction) return reviewing && !complete;
    if (reviewing) return false;
    final sq = action.codeUnitAt(0) - 48;
    if (sq < 0 || sq >= 64) return false;
    final piece = position.pieces[sq];
    if (piece != null && piece.white) {
      return position.legalMoves(true).any((m) => m.from == sq);
    }
    return targets.contains(sq);
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    if (action == advanceAction) {
      _round++;
      _selected = null;
      _played = null;
      _board = null;
      _reply = null;
      _won = false;
      return true;
    }
    final sq = action.codeUnitAt(0) - 48;
    final piece = position.pieces[sq];
    if (piece != null && piece.white) {
      _selected = sq;
    } else {
      final move = (from: _selected!, to: sq);
      _selected = null;
      if (awaitingKey) {
        if (move == answer) {
          final after = position.play(move);
          _reply = after.legalMoves(false).first;
          _board = after.play(_reply!);
        } else {
          _played = move;
        }
        return true;
      }
      _played = move;
      _won = position.play(move).mated(false);
      if (_won) _correct++;
    }
    return true;
  }
}

/// Score version for Mate in One runs.
const mateInOneScoreVersion = MateInOneRun.scoreVersion;
