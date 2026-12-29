import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import '../framework/recall_round.dart';
import 'face_name_art.dart';
import 'face_name_rules.dart';
import 'face_name_session.dart';
import '../language/language_choice.dart';

class FaceNameScreen extends StatelessWidget {
  const FaceNameScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final FaceNameStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final local = languageForLocale(
      Localizations.localeOf(context),
      FaceNameDeck.languages,
    );
    return ChoiceTrainingScreen<FaceNameRun, FaceNameSession, FaceNameConflict>(
      initialSeed: initialSeed,
      title: copy.faceNameTitle,
      introduction: copy.faceNameIntroduction,
      resultTitle: copy.faceNameResult,
      resultSummary: (copy, run) =>
          copy.faceNameHits(run.hits, run.opportunities),
      tierDescription: (index) {
        final tier = FaceNameTier.values[index];
        return copy.faceNameScope(tier.rounds, tier.pairs, tier.delaySeconds);
      },
      practice: () => FaceNameRun(FaceNameDeck.practice(local)),
      playRound: _play,
      actions: (
        active: store.activeFaceName,
        latest: store.latestFaceName,
        start: (seed, tier) => store.startFaceName(
          seed: seed,
          tier: FaceNameTier.values[tier],
          language: local,
        ),
        save: (session, action, elapsed) =>
            store.saveFaceName(session, action, activeMs: elapsed),
        saveTime: store.saveFaceNameTime,
        discard: store.discardFaceName,
      ),
    );
  }
}

String _description(AppLocalizations copy, FictionalPortrait portrait) =>
    copy.faceNameDescribe(
      copy.faceNameHair(portrait.hair.name),
      copy.faceNameAccessory(portrait.accessory.name),
    );

PlayRound _play(
  BuildContext context,
  FaceNameRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final studying = run.phase == FaceNamePhase.study;
  final matching = run.phase == FaceNamePhase.matching;
  final query = run.puzzle.query;
  final total = query.length;
  final study = PlayAsk(copy.faceNameStudy, note: copy.faceNameStudyHint);
  PlayAsk match(bool all) => PlayAsk(
    all ? copy.faceNameAllChosen : copy.faceNamePrompt,
    note: copy.faceNameProgress(all ? total : run.count, total),
  );
  final asks = [study, match(true), match(false)];
  final hits = run.reviewing ? copy.faceNameHits(run.roundHits, total) : '';
  // Faces with a name under them: to learn, as answered, and as they were.
  Widget faces(List<FaceBinding> pairs, String? Function(int index) name) =>
      RecallGrid(
        run: run,
        count: pairs.length,
        maxAspect: 1.3,
        minAspect: 1,
        look: (index) => studying
            ? PieceLook.lit
            : run.reviewing
            ? run.answers[index] == pairs[index].name
                  ? PieceLook.right
                  : PieceLook.wrong
            : PieceLook.idle,
        content: (index, look, ink) => switch (name(index)) {
          final name? => _Face(
            pairs[index].portrait,
            name,
            ink,
            struck: run.reviewing && run.answers[index] != pairs[index].name
                ? run.answers[index]
                : null,
          ),
          null => null,
        },
        label: (index) => switch (name(index)) {
          final name? => [
            copy.faceNameProfile(
              _description(copy, pairs[index].portrait),
              name,
            ),
            if (run.reviewing)
              run.answers[index] == name
                  ? copy.faceNameMatch
                  : copy.faceNameGuessed(run.answers[index]),
          ].join('. '),
          null => null,
        },
      );
  final names = run.puzzle.options;
  final Widget board = switch (run.phase) {
    FaceNamePhase.study => faces(
      run.puzzle.study,
      (index) => run.puzzle.study[index].name,
    ),
    FaceNamePhase.delay => faces(run.puzzle.study, (_) => null),
    FaceNamePhase.review => faces(query, (index) => query[index].name),
    FaceNamePhase.matching when run.hasAll => faces(
      query,
      (index) => run.answers[index],
    ),
    FaceNamePhase.matching => SampleBoard(
      height: 210,
      aspect: 1,
      share: .38,
      label: _description(copy, run.current.portrait),
      sample: _Portrait(run.current.portrait),
      board: RecallGrid(
        run: run,
        send: act,
        count: names.length,
        maxAspect: .7,
        minAspect: .45,
        look: (index) =>
            run.canApply('$index') ? PieceLook.idle : PieceLook.rest,
        content: (index, look, ink) =>
            PieceText(names[index], color: ink, size: 26),
        label: (index) => names[index],
        action: (index) => run.canApply('$index') ? '$index' : null,
      ),
    ),
  };
  final least = PlayGrid.least(names.length) + 150;
  final extras = Visibility.maintain(
    visible: matching,
    child: TextButton(
      onPressed: act != null && matching && run.count > 0
          ? () => act(FaceNameRun.undoAction)
          : null,
      child: Text(copy.faceNameUndo),
    ),
  );
  if (run.phase == FaceNamePhase.delay) {
    return hiddenRound(
      context,
      duration: run.deck.delay,
      heading: copy.faceNameHidden,
      waiting: copy.faceNameWaiting,
      ready: copy.faceNameReady,
      label: copy.faceNameBegin,
      reveal: act == null ? null : () => act(FaceNameRun.revealAction),
      board: board,
      asks: asks,
      minBoard: least,
      extras: extras,
    );
  }
  return PlayRound(
    ask: studying
        ? study
        : matching
        ? match(run.hasAll)
        : PlayAsk(hits),
    asks: [
      ...asks,
      PlayAsk(copy.faceNameHidden, note: copy.faceNameWaiting),
    ],
    board: board,
    minBoard: least,
    said: run.reviewing ? saidVerdict(context, run.correct, hits) : null,
    action: studying
        ? FilledButton(
            onPressed: act == null ? null : () => act(FaceNameRun.hideAction),
            child: Text(copy.faceNameHide),
          )
        : FilledButton(
            onPressed: act != null && run.hasAll
                ? () => act(FaceNameRun.submitAction)
                : null,
            child: Text(copy.faceNameCheck),
          ),
    extras: extras,
  );
}

class _Portrait extends StatelessWidget {
  const _Portrait(this.portrait);

  final FictionalPortrait portrait;

  @override
  Widget build(BuildContext context) =>
      FittedBox(child: FictionalPortraitArt(portrait));
}

/// A portrait with its name, and the wrong name where one was given.
class _Face extends StatelessWidget {
  const _Face(this.portrait, this.name, this.ink, {this.struck});

  final FictionalPortrait portrait;
  final String name;
  final Color ink;
  final String? struck;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 6, 4, 4),
    child: Column(
      children: [
        Expanded(flex: struck == null ? 5 : 4, child: _Portrait(portrait)),
        if (struck case final struck?) ...[
          Expanded(flex: 2, child: _marked(false, struck)),
          Expanded(flex: 2, child: _marked(true, name)),
        ] else
          Expanded(
            flex: 2,
            child: PieceText(name, color: ink, size: 24, pad: _pad),
          ),
      ],
    ),
  );

  /// The name given and the right one, told apart by their marks.
  Widget _marked(bool right, String name) => Row(
    children: [
      const SizedBox(width: 6),
      VerdictMark(right, 1, ink, 17),
      Expanded(
        child: PieceText(name, color: ink, size: 24, pad: _pad),
      ),
    ],
  );

  static const _pad = EdgeInsets.symmetric(horizontal: 4);
}
