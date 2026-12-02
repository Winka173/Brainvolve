import '../framework/choice_run.dart';
import '../framework/seeded_random.dart';
import '../memory/symbol_recall_rules.dart';

enum SymbolScannerTier {
  starter(4, 6, [0, 1, 2, 2], 7500),
  standard(5, 8, [0, 1, 2, 2, 3], 6200),
  advanced(6, 10, [0, 1, 1, 2, 3, 3], 5100);

  const SymbolScannerTier(this.rounds, this.density, this.quota, this.rowMs);

  final int rounds;
  final int density;
  final List<int> quota;
  final int rowMs;
}

enum SymbolScannerMode { selfPaced, timed }

final class ScannerLine {
  ScannerLine(Iterable<RecallGlyph> glyphs, RecallGlyph cue)
    : glyphs = List.unmodifiable(glyphs),
      matches = Set.unmodifiable([
        for (final (index, glyph) in glyphs.indexed)
          if (glyph == cue) index,
      ]);

  final List<RecallGlyph> glyphs;
  final Set<int> matches;
}

final class ScannerPanel {
  ScannerPanel(this.cue, Iterable<ScannerLine> lines)
    : lines = List.unmodifiable(lines);

  final RecallGlyph cue;
  final List<ScannerLine> lines;
}

final class SymbolScannerDeck {
  SymbolScannerDeck({required int seed, required this.tier})
    : panels = _generate(seed, tier);

  SymbolScannerDeck.practice()
    : tier = SymbolScannerTier.starter,
      panels = List.unmodifiable([
        ScannerPanel(_practiceCue, [
          ScannerLine([
            _practiceCue,
            (shape: GlyphShape.ring, detail: GlyphDetail.slash),
            (shape: GlyphShape.cross, detail: GlyphDetail.dot),
            _practiceCue,
            (shape: GlyphShape.spike, detail: GlyphDetail.slash),
            (shape: GlyphShape.ring, detail: GlyphDetail.split),
          ], _practiceCue),
          ScannerLine([
            (shape: GlyphShape.ring, detail: GlyphDetail.slash),
            (shape: GlyphShape.cross, detail: GlyphDetail.dot),
            (shape: GlyphShape.ring, detail: GlyphDetail.split),
            (shape: GlyphShape.arch, detail: GlyphDetail.dot),
            (shape: GlyphShape.ring, detail: GlyphDetail.slash),
            (shape: GlyphShape.square, detail: GlyphDetail.dot),
          ], _practiceCue),
        ]),
      ]);

  static const gameId = 'ATT06';
  static const generatorVersion = 1;
  static const maxSeed = SeededRandom.maxSeed;
  static const _practiceCue = (shape: GlyphShape.ring, detail: GlyphDetail.dot);
  static final _glyphs = [
    for (final shape in GlyphShape.values)
      for (final detail in GlyphDetail.values) (shape: shape, detail: detail),
  ];

  final SymbolScannerTier tier;
  final List<ScannerPanel> panels;

  static List<ScannerPanel> _generate(int seed, SymbolScannerTier tier) {
    RangeError.checkValueInInterval(seed, 1, maxSeed, 'seed');
    final random = SeededRandom(seed);
    final cues = _glyphs.toList();
    random.shuffle(cues);
    return List.unmodifiable(
      cues.take(tier.rounds).map((cue) {
        final schedule = tier.quota.toList();
        random.shuffle(schedule);
        final close = _glyphs
            .where(
              (glyph) =>
                  glyph != cue &&
                  (glyph.shape == cue.shape || glyph.detail == cue.detail),
            )
            .toList();
        final distant = _glyphs
            .where(
              (glyph) => glyph.shape != cue.shape && glyph.detail != cue.detail,
            )
            .toList();
        return ScannerPanel(cue, [
          for (final quota in schedule)
            ScannerLine(_line(random, cue, quota, tier, close, distant), cue),
        ]);
      }),
    );
  }

  static List<RecallGlyph> _line(
    SeededRandom random,
    RecallGlyph cue,
    int matches,
    SymbolScannerTier tier,
    List<RecallGlyph> close,
    List<RecallGlyph> distant,
  ) {
    final glyphs = List.generate(tier.density, (cell) {
      if (cell < matches) return cue;
      final near = switch (tier) {
        SymbolScannerTier.starter => (cell - matches).isEven,
        SymbolScannerTier.standard => (cell - matches) % 3 != 2,
        SymbolScannerTier.advanced => true,
      };
      final candidates = near ? close : distant;
      return candidates[random.next(candidates.length)];
    });
    random.shuffle(glyphs);
    return glyphs;
  }
}

typedef ScanReview = ({Set<int> picked, Set<int> matches});

final class SymbolScannerRun implements RoundRun {
  SymbolScannerRun(this.deck, this.mode);

  static const scoreVersion = 1;
  static const beginAction = '~';
  static const nextLineAction = '+';
  static const advanceAction = ChoiceRun.advanceAction;

  final SymbolScannerDeck deck;
  final SymbolScannerMode mode;
  final _picked = <int>{};
  final _sealed = <ScanReview>[];
  var _round = 0;
  var _line = 0;
  var _hits = 0;
  var _mistakes = 0;
  var _missed = 0;
  var _started = false;
  var _reviewing = false;
  var rowOpenedMs = 0;
  var activeMs = 0;

  @override
  int get round => _round;
  @override
  int get roundCount => deck.panels.length;
  @override
  bool get reviewing => _reviewing;
  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  bool get correct => reviewing && panelReview.every((row) => _same(row));
  @override
  int get points {
    final denominator = 2 * _hits + missed + mistakes;
    return denominator == 0 ? 0 : (200 * _hits / denominator).round();
  }

  bool get started => _started;
  int get currentLine => _line;
  bool get timed => mode == SymbolScannerMode.timed;
  int get remainingMs =>
      (rowOpenedMs + deck.tier.rowMs - activeMs).clamp(0, deck.tier.rowMs);
  ScannerPanel get panel => deck.panels[round];
  ScannerLine get line => panel.lines[currentLine];
  Set<int> get picked => Set.unmodifiable(_picked);
  List<ScanReview> get panelReview => List.unmodifiable(_sealed);
  int get hits => _hits;
  int get mistakes => _mistakes;
  int get missed => _missed;

  static String mark(int cell) => cell.toRadixString(36);

  @override
  bool canApply(String action) {
    if (reviewing) return action == advanceAction && !complete;
    if (!started) return action == beginAction;
    if (action == nextLineAction) return true;
    if (timed && remainingMs == 0) return false;
    final cell = int.tryParse(action, radix: 36);
    return cell != null &&
        cell >= 0 &&
        cell < line.glyphs.length &&
        mark(cell) == action;
  }

  bool applyAt(String action, int measuredMs) {
    if (measuredMs < activeMs) return false;
    final previous = activeMs;
    activeMs = measuredMs;
    if (apply(action)) return true;
    activeMs = previous;
    return false;
  }

  @override
  bool apply(String action) {
    if (!canApply(action)) return false;
    switch (action) {
      case beginAction:
        _started = true;
        rowOpenedMs = activeMs;
      case nextLineAction:
        _seal();
      case advanceAction:
        _round++;
        _line = 0;
        _started = false;
        _reviewing = false;
        _sealed.clear();
      default:
        final cell = int.parse(action, radix: 36);
        if (!_picked.remove(cell)) _picked.add(cell);
    }
    return true;
  }

  void _seal() {
    final matches = line.matches;
    _hits += _picked.intersection(matches).length;
    _mistakes += _picked.difference(matches).length;
    _missed += matches.difference(_picked).length;
    _sealed.add((picked: picked, matches: matches));
    _picked.clear();
    if (currentLine + 1 == panel.lines.length) {
      _reviewing = true;
    } else {
      _line++;
      rowOpenedMs = activeMs;
    }
  }

  static bool _same(ScanReview line) =>
      line.picked.length == line.matches.length &&
      line.picked.containsAll(line.matches);
}
