import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/paced_window.dart';
import '../framework/play/play.dart';
import '../framework/choice_training_screen.dart';
import '../memory/symbol_recall_art.dart';
import '../memory/symbol_recall_rules.dart';
import 'symbol_scanner_rules.dart';
import 'symbol_scanner_session.dart';

class SymbolScannerScreen extends StatefulWidget {
  const SymbolScannerScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final SymbolScannerStore store;

  @override
  State<SymbolScannerScreen> createState() => _SymbolScannerScreenState();
}

class _SymbolScannerScreenState extends State<SymbolScannerScreen> {
  var _mode = SymbolScannerMode.selfPaced;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final store = widget.store;
    return ChoiceTrainingScreen<
      SymbolScannerRun,
      SymbolScannerSession,
      SymbolScannerConflict
    >(
      initialSeed: widget.initialSeed,
      title: copy.symbolScannerTitle,
      introduction: copy.symbolScannerIntro,
      resultTitle: copy.symbolScannerResult,
      resultSummary: (copy, run) =>
          copy.symbolScannerGrade(run.hits, run.missed, run.mistakes),
      tierDescription: (index) {
        final tier = SymbolScannerTier.values[index];
        return copy.symbolScannerScope(
          tier.rounds,
          tier.quota.length,
          tier.density,
        );
      },
      setupExtra: _modePicker,
      practice: () => SymbolScannerRun(
        SymbolScannerDeck.practice(),
        SymbolScannerMode.selfPaced,
      ),
      playRound: _play,
      actions: (
        active: store.activeSymbolScanner,
        latest: store.latestSymbolScanner,
        start: (seed, tier) => store.startSymbolScanner(
          seed: seed,
          tier: SymbolScannerTier.values[tier],
          mode: _mode,
        ),
        save: (session, action, elapsed) =>
            store.saveSymbolScanner(session, action, activeMs: elapsed),
        saveTime: store.saveSymbolScannerTime,
        discard: store.discardSymbolScanner,
      ),
    );
  }

  Widget _modePicker(BuildContext context, bool locked) {
    final copy = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChoiceHeading(copy.symbolScannerMode),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final mode in SymbolScannerMode.values)
              ChoiceChip(
                selected: _mode == mode,
                label: Text(
                  mode == SymbolScannerMode.timed
                      ? copy.symbolScannerTimed
                      : copy.symbolScannerSelfPaced,
                ),
                onSelected: locked ? null : (_) => setState(() => _mode = mode),
              ),
          ],
        ),
      ],
    );
  }
}

PlayRound _play(
  BuildContext context,
  SymbolScannerRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);

  final cue = run.panel.cue;
  final lines = run.panel.lines.length;
  final timed = run.timed;
  final open = run.started && !run.reviewing;
  final name = _glyph(copy, cue);
  final last = run.currentLine + 1 == lines;
  PlayAsk ask(String? line) =>
      PlayAsk(copy.symbolScannerTarget, note: name, line: line, brief: timed);
  final help = timed
      ? copy.symbolScannerTimedHelp(run.deck.tier.rowMs / 1000)
      : null;
  void Function()? go(String action) => act == null ? null : () => act(action);
  final sample = PieceInk(
    PlayTone.onFace,
    child: FittedBox(child: RecallGlyphArt(cue, size: 60)),
  );
  Widget row(ValueChanged<String>? queue, bool live) => _ScanRow(
    glyphs: run.line.glyphs,
    marked: run.picked,
    round: run.round,
    act: live ? queue : null,
  );
  return PlayRound(
    ask: run.reviewing
        ? PlayAsk(copy.symbolScannerReview, note: name)
        : ask(open ? copy.symbolScannerLine(run.currentLine + 1, lines) : help),
    asks: [
      ask(help),
      ask(copy.symbolScannerLine(lines, lines)),
      if (run.reviewing) PlayAsk(copy.symbolScannerReview, note: name),
    ],
    // Every row is there to read.
    auto: false,
    minBoard: run.reviewing
        ? lines * (run.panel.lines.first.glyphs.length > 6 ? 104 : 56)
        : SampleBoard.least(
            (run.panel.lines.first.glyphs.length / 2).ceil() * 54.0,
          ),
    time: open && timed
        ? PlayTime(
            id: (run.round, run.currentLine),
            total: Duration(milliseconds: run.deck.tier.rowMs),
            left: Duration(milliseconds: run.remainingMs),
          )
        : null,
    action: run.started
        ? FilledButton(
            onPressed: go(SymbolScannerRun.nextLineAction),
            child: Text(
              last ? copy.symbolScannerCheck : copy.symbolScannerNext,
              textAlign: TextAlign.center,
            ),
          )
        : FilledButton(
            onPressed: go(SymbolScannerRun.beginAction),
            child: Text(copy.symbolScannerBegin, textAlign: TextAlign.center),
          ),
    board: run.reviewing
        ? Column(
            spacing: 8,
            children: [
              for (final (i, line) in run.panelReview.indexed)
                Expanded(
                  child: Semantics(
                    container: true,
                    label: copy.symbolScannerLine(i + 1, lines),
                    explicitChildNodes: true,
                    child: _ScanRow(
                      glyphs: run.panel.lines[i].glyphs,
                      marked: line.picked,
                      answers: line.matches,
                      round: run.round,
                    ),
                  ),
                ),
            ],
          )
        : SampleBoard(
            sample: sample,
            aspect: 1.2,
            board: !open
                ? PlayGrid(
                    count: run.panel.lines.first.glyphs.length,
                    maxAspect: 1.2,
                    builder: (context, i) => const SizedBox(),
                  )
                : BufferedRoundInput(
                    key: ValueKey((run.round, run.currentLine)),
                    run: run,
                    send: act,
                    builder: (context, queue) => timed
                        ? PacedWindow(
                            key: ValueKey((run.round, run.currentLine)),
                            total: run.deck.tier.rowMs,
                            left: run.remainingMs,
                            onEnd: go(SymbolScannerRun.nextLineAction),
                            builder: (context, open) => row(queue, open),
                          )
                        : row(queue, true),
                  ),
          ),
  );
}

/// The symbols of one row: large pieces to mark, or small ones that show how
/// they were marked.
class _ScanRow extends StatelessWidget {
  const _ScanRow({
    required this.glyphs,
    required this.marked,
    required this.round,
    this.answers,
    this.act,
  });

  final List<RecallGlyph> glyphs;
  final Set<int> marked;
  final Set<int>? answers;
  final int round;
  final ValueChanged<String>? act;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final answers = this.answers, act = this.act;
    return PlayGrid(
      count: glyphs.length,
      columns: answers == null
          ? null
          : glyphs.length > 6
          ? glyphs.length ~/ 2
          : glyphs.length,
      maxAspect: 1.2,
      builder: (context, i) {
        final mine = marked.contains(i);
        final target = answers?.contains(i) ?? false;
        final name = copy.symbolScannerCell(i + 1, _glyph(copy, glyphs[i]));
        return PlayPiece(
          quick: true,
          look: markLook(marked: mine, target: target, graded: answers != null),
          face: PlayTheme.of(context).face(round),
          selected: answers == null ? mine : null,
          label: answers == null
              ? name
              : copy.symbolScannerReviewed(
                  name,
                  target
                      ? mine
                            ? copy.symbolScannerHit
                            : copy.symbolScannerMissed
                      : mine
                      ? copy.symbolScannerMistake
                      : copy.symbolScannerIgnored,
                ),
          onTap: act == null ? null : () => act(SymbolScannerRun.mark(i)),
          content: (look, ink) => MarkFace(
            look,
            ink,
            child: Padding(
              padding: const EdgeInsets.all(3),
              child: PieceInk(
                ink,
                child: FittedBox(child: RecallGlyphArt(glyphs[i], size: 44)),
              ),
            ),
          ),
        );
      },
    );
  }
}

String _glyph(AppLocalizations copy, RecallGlyph glyph) =>
    copy.symbolRecallDescribe(
      copy.symbolRecallShape(glyph.shape.name),
      copy.symbolRecallDetail(glyph.detail.name),
    );
