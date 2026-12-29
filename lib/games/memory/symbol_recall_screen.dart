import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'symbol_recall_art.dart';
import 'symbol_recall_rules.dart';
import 'symbol_recall_session.dart';

class SymbolRecallScreen extends StatelessWidget {
  const SymbolRecallScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final SymbolRecallStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      SymbolRecallRun,
      SymbolRecallSession,
      SymbolRecallConflict
    >(
      initialSeed: initialSeed,
      title: copy.symbolRecallTitle,
      introduction: copy.symbolRecallIntro,
      resultTitle: copy.symbolRecallResult,
      resultSummary: (copy, run) =>
          copy.symbolRecallGrade(run.hits, run.opportunities),
      tierDescription: (index) {
        final tier = SymbolRecallTier.values[index];
        return copy.symbolRecallScope(
          tier.rounds,
          tier.studyCount,
          tier.trayCount,
        );
      },
      practice: () => SymbolRecallRun(SymbolRecallDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeSymbolRecall,
        latest: store.latestSymbolRecall,
        start: (seed, tier) => store.startSymbolRecall(
          seed: seed,
          tier: SymbolRecallTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveSymbolRecall(session, action, activeMs: elapsed),
        saveTime: store.saveSymbolRecallTime,
        discard: store.discardSymbolRecall,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  SymbolRecallRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final tray = run.puzzle.tray;
  final studying = run.phase == SymbolRecallPhase.study;
  final recalling = run.phase == SymbolRecallPhase.recall;
  final asking = recalling && !run.allAnswered;
  String status(bool seen) =>
      seen ? copy.symbolRecallSeen : copy.symbolRecallNew;
  bool seen(int index) => run.puzzle.target.contains(tray[index]);
  final study = PlayAsk(
    copy.symbolRecallStudy,
    note: copy.symbolRecallStudyHint,
  );
  PlayAsk prompt(bool all, int done) => PlayAsk(
    all ? copy.symbolRecallAll : copy.symbolRecallPrompt,
    note: copy.symbolRecallProgress(done, tray.length),
  );
  final grade = run.reviewing
      ? copy.symbolRecallGrade(run.roundHits, tray.length)
      : '';
  final Widget board;
  if (studying) {
    board = PlayExposure(
      id: run.round,
      duration: run.deck.exposure,
      hide: act == null ? null : () => act(SymbolRecallRun.hideAction),
      builder: (context, shown) => RecallGrid(
        run: run,
        count: run.puzzle.study.length,
        instant: true,
        maxAspect: 1,
        minAspect: .9,
        look: (_) => shown ? PieceLook.lit : PieceLook.idle,
        content: (index, look, ink) =>
            shown ? _Glyph(run.puzzle.study[index], ink) : null,
        label: (index) =>
            shown ? _describe(copy, run.puzzle.study[index]) : null,
      ),
    );
  } else if (asking) {
    board = SampleBoard(
      height: 230,
      aspect: 1,
      share: .5,
      label: _describe(copy, run.current),
      sample: _Glyph(run.current, PlayTone.onFace),
      board: RecallGrid(
        run: run,
        send: act,
        count: 2,
        instant: true,
        maxAspect: .72,
        minAspect: .4,
        look: (_) => PieceLook.idle,
        content: (index, look, ink) =>
            PieceText(status(index == 0), color: ink, size: 26),
        label: (index) => status(index == 0),
        action: (index) => index == 0 ? 'y' : 'n',
      ),
    );
  } else {
    // What was said about every symbol, and what was true.
    board = RecallGrid(
      run: run,
      count: tray.length,
      instant: true,
      maxAspect: 1.15,
      minAspect: .9,
      look: (index) => run.reviewing
          ? placeLook(run.answers[index] == seen(index))
          : PieceLook.idle,
      content: (index, look, ink) => NamedFace(
        name: status(run.reviewing ? seen(index) : run.answers[index]),
        ink: ink,
        size: 19,
        child: RecallGlyphArt.ink(tray[index], ink: ink, size: 64),
      ),
      label: (index) {
        final described = _describe(copy, tray[index]);
        return run.reviewing
            ? '$described. ${copy.symbolRecallReview(run.answers[index] == seen(index) ? 'correct' : 'incorrect', status(seen(index)))}'
            : '$described. ${status(run.answers[index])}';
      },
    );
  }
  return PlayRound(
    ask: studying
        ? study
        : recalling
        ? prompt(run.allAnswered, run.answers.length)
        : PlayAsk(grade),
    asks: [study, prompt(true, tray.length), prompt(false, tray.length)],
    said: run.reviewing ? saidVerdict(context, run.correct, grade) : null,
    minBoard: 260,
    board: board,
    action: Visibility.maintain(
      visible: recalling,
      child: FilledButton(
        onPressed: act != null && recalling && run.allAnswered
            ? () => act(SymbolRecallRun.gradeAction)
            : null,
        child: Text(copy.symbolRecallCheck),
      ),
    ),
    extras: Visibility.maintain(
      visible: recalling,
      child: TextButton(
        onPressed: act != null && recalling && run.answers.isNotEmpty
            ? () => act(SymbolRecallRun.undoAction)
            : null,
        child: Text(copy.symbolRecallUndo),
      ),
    ),
  );
}

String _describe(AppLocalizations copy, RecallGlyph glyph) =>
    copy.symbolRecallDescribe(
      copy.symbolRecallShape(glyph.shape.name),
      copy.symbolRecallDetail(glyph.detail.name),
    );

class _Glyph extends StatelessWidget {
  const _Glyph(this.glyph, this.ink);

  final RecallGlyph glyph;
  final Color ink;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(8),
    child: FittedBox(child: RecallGlyphArt.ink(glyph, ink: ink, size: 64)),
  );
}
