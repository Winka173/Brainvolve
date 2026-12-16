import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'four_groups_rules.dart';
import 'theme_search_rules.dart';
import 'theme_search_session.dart';
import 'language_choice.dart';

class ThemeSearchScreen extends StatelessWidget {
  const ThemeSearchScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ThemeSearchStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final language = languageForLocale(
      Localizations.localeOf(context),
      FourGroupsDeck.languages,
    );
    return ChoiceTrainingScreen<
      ThemeSearchRun,
      ThemeSearchSession,
      ThemeSearchConflict
    >(
      initialSeed: initialSeed,
      title: copy.themeSearchTitle,
      introduction: copy.themeSearchIntro,
      resultTitle: copy.themeSearchResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.foundTotal, run.totalWords),
      tierDescription: (index) {
        final tier = ThemeSearchTier.values[index];
        return switch (tier) {
          ThemeSearchTier.starter => copy.themeSearchScopeStraight(
            tier.rounds,
            tier.side,
          ),
          ThemeSearchTier.standard => copy.themeSearchScopeDiagonal(
            tier.rounds,
            tier.side,
          ),
          ThemeSearchTier.advanced => copy.themeSearchScopeAny(
            tier.rounds,
            tier.side,
          ),
        };
      },
      practice: () => ThemeSearchRun(ThemeSearchDeck.practice(language)),
      buildBoard: _board,
      actions: (
        active: store.activeThemeSearch,
        latest: store.latestThemeSearch,
        start: (seed, tier) => store.startThemeSearch(
          seed: seed,
          tier: ThemeSearchTier.values[tier],
          language: language,
        ),
        save: (session, action, elapsed) =>
            store.saveThemeSearch(session, action, activeMs: elapsed),
        saveTime: store.saveThemeSearchTime,
        discard: store.discardThemeSearch,
      ),
    );
  }
}

const _marks = [
  Color(0x99facc15),
  Color(0x9934d399),
  Color(0x9960a5fa),
  Color(0x99c084fc),
];

List<Widget> _board(
  BuildContext context,
  ThemeSearchRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final board = run.board;
  final input = run.reviewing ? null : act;
  return [
    Text(
      copy.languageContentReview,
      style: Theme.of(context).textTheme.bodySmall,
    ),
    const SizedBox(height: 8),
    ChoiceHeading(copy.themeSearchTheme(board.theme)),
    const SizedBox(height: 4),
    Semantics(
      liveRegion: true,
      child: Text(switch (run.lastFind) {
        null => run.anchor == null ? copy.themeSearchHint : copy.themeSearchEnd,
        true => copy.wordGridAccepted,
        false => copy.themeSearchMiss,
      }),
    ),
    const SizedBox(height: 12),
    _Grid(run: run, act: input),
    const SizedBox(height: 12),
    Wrap(
      spacing: 8,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      children: [
        for (final (i, w) in board.words.indexed)
          Chip(
            backgroundColor: run.found.contains(i) ? _marks[i % 4] : null,
            label: Text(
              w.shown.toUpperCase(),
              style: TextStyle(
                decoration: run.found.contains(i)
                    ? TextDecoration.lineThrough
                    : null,
              ),
            ),
          ),
      ],
    ),
    if (!run.reviewing) ...[
      const SizedBox(height: 8),
      TextButton(
        onPressed: input != null
            ? () => input(ThemeSearchRun.finishAction)
            : null,
        child: Text(copy.wordGridFinish),
      ),
    ],
  ];
}

class _Grid extends StatefulWidget {
  const _Grid({required this.run, required this.act});

  final ThemeSearchRun run;
  final ValueChanged<String>? act;

  @override
  State<_Grid> createState() => _GridState();
}

class _GridState extends State<_Grid> {
  double _cell = 0;
  int? _downCell;

  int? _at(Offset p) {
    final n = widget.run.board.side;
    final c = (p.dx / _cell).floor(), r = (p.dy / _cell).floor();
    return c < 0 || r < 0 || c >= n || r >= n ? null : r * n + c;
  }

  void _send(int cell) {
    final act = widget.act;
    final action = ThemeSearchRun.cellAction(cell);
    if (act != null && widget.run.canApply(action)) act(action);
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final run = widget.run;
    final board = run.board;
    final n = board.side;
    final shown = {
      ...run.found,
      if (run.reviewing)
        for (var i = 0; i < board.words.length; i++) i,
    };
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.maxWidth.clamp(0.0, 380.0);
        _cell = size / n;
        return Center(
          child: Semantics(
            container: true,
            label: copy.wordGridBoard(n),
            child: Listener(
              // A drag from the first letter to the last selects the word;
              // two taps do the same.
              onPointerDown: (e) {
                _downCell = _at(e.localPosition);
                if (_downCell != null) _send(_downCell!);
              },
              onPointerUp: (e) {
                final up = _at(e.localPosition);
                if (up != null && up != _downCell && run.anchor != null) {
                  _send(up);
                }
                _downCell = null;
              },
              child: SizedBox.square(
                dimension: size,
                child: CustomPaint(
                  painter: _FoundPainter(
                    side: n,
                    lines: [
                      for (final i in shown)
                        (
                          board.words[i].cells.first,
                          board.words[i].cells.last,
                          run.found.contains(i)
                              ? _marks[i % 4]
                              : scheme.outline.withValues(alpha: .35),
                        ),
                    ],
                  ),
                  child: GridView.count(
                    crossAxisCount: n,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: EdgeInsets.zero,
                    children: [
                      for (final (cell, letter) in board.letters.indexed)
                        Semantics(
                          button: true,
                          selected: run.anchor == cell,
                          label: copy.wordGridCell(
                            cell ~/ n + 1,
                            cell % n + 1,
                            letter.toUpperCase(),
                          ),
                          excludeSemantics: true,
                          onTap: widget.act == null ? null : () => _send(cell),
                          child: Container(
                            margin: const EdgeInsets.all(1),
                            decoration: BoxDecoration(
                              color: run.anchor == cell
                                  ? scheme.primaryContainer
                                  : null,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              letter.toUpperCase(),
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FoundPainter extends CustomPainter {
  _FoundPainter({required this.side, required this.lines});

  final int side;
  final List<(int, int, Color)> lines;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / side;
    Offset centre(int i) =>
        Offset((i % side + .5) * cell, (i ~/ side + .5) * cell);
    for (final (a, b, colour) in lines) {
      canvas.drawLine(
        centre(a),
        centre(b),
        Paint()
          ..color = colour
          ..strokeWidth = cell * .7
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_FoundPainter old) => old.lines.length != lines.length;
}
