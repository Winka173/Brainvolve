import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/hidden_study_interval.dart';
import '../language/word_builder_rules.dart';
import 'face_name_art.dart';
import 'face_name_rules.dart';
import 'face_name_session.dart';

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
    final local = Localizations.localeOf(context).languageCode == 'vi'
        ? WordLanguage.vietnamese
        : WordLanguage.english;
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
      buildBoard: _board,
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

List<Widget> _board(
  BuildContext context,
  FaceNameRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  return switch (run.phase) {
    FaceNamePhase.study => [
      ChoiceHeading(copy.faceNameStudy),
      const SizedBox(height: 8),
      Text(copy.faceNameStudyHint),
      const SizedBox(height: 12),
      _profiles(context, run.puzzle.study),
      const SizedBox(height: 18),
      FilledButton(
        onPressed: act == null ? null : () => act(FaceNameRun.hideAction),
        child: Text(copy.faceNameHide),
      ),
    ],
    FaceNamePhase.delay => [
      HiddenStudyInterval(
        duration: run.deck.delay,
        heading: copy.faceNameHidden,
        waiting: copy.faceNameWaiting,
        ready: copy.faceNameReady,
        revealLabel: copy.faceNameBegin,
        reveal: act == null ? null : () => act(FaceNameRun.revealAction),
      ),
    ],
    FaceNamePhase.matching => _matching(context, run, act),
    FaceNamePhase.review => [
      ChoiceHeading(copy.faceNameHits(run.roundHits, run.puzzle.query.length)),
      const SizedBox(height: 12),
      _profiles(context, run.puzzle.query, guesses: run.answers),
    ],
  };
}

String _description(AppLocalizations copy, FictionalPortrait portrait) =>
    copy.faceNameDescribe(
      copy.faceNameHair(portrait.hair.name),
      copy.faceNameAccessory(portrait.accessory.name),
    );

Widget _profiles(
  BuildContext context,
  List<FaceBinding> pairs, {
  List<String>? guesses,
}) {
  final copy = AppLocalizations.of(context);
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  return LayoutBuilder(
    builder: (context, limits) {
      const gap = 8.0;
      final columns = limits.maxWidth >= 450 ? 3 : 2;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final (index, pair) in pairs.indexed)
            Semantics(
              container: true,
              label: [
                copy.faceNameProfile(
                  _description(copy, pair.portrait),
                  pair.name,
                ),
                if (guesses != null)
                  guesses[index] == pair.name
                      ? copy.faceNameMatch
                      : copy.faceNameGuessed(guesses[index]),
              ].join('. '),
              excludeSemantics: true,
              child: Container(
                width: (limits.maxWidth - (columns - 1) * gap) / columns - .1,
                padding: const EdgeInsets.fromLTRB(4, 6, 4, 9),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colors.outlineVariant),
                ),
                child: Column(
                  children: [
                    FictionalPortraitArt(pair.portrait),
                    Text(
                      pair.name,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleMedium,
                    ),
                    if (guesses != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          guesses[index] == pair.name
                              ? copy.faceNameMatch
                              : copy.faceNameGuessed(guesses[index]),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: guesses[index] == pair.name
                                ? colors.primary
                                : colors.error,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}

List<Widget> _matching(
  BuildContext context,
  FaceNameRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final total = run.puzzle.query.length;
  return [
    ChoiceHeading(run.hasAll ? copy.faceNameAllChosen : copy.faceNamePrompt),
    const SizedBox(height: 8),
    Text(copy.faceNameProgress(run.count, total)),
    const SizedBox(height: 12),
    if (run.hasAll)
      FilledButton(
        onPressed: act == null ? null : () => act(FaceNameRun.submitAction),
        child: Text(copy.faceNameCheck),
      )
    else ...[
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: Semantics(
          container: true,
          liveRegion: true,
          label: _description(copy, run.current.portrait),
          excludeSemantics: true,
          child: FictionalPortraitArt(run.current.portrait, size: 126),
        ),
      ),
      const SizedBox(height: 12),
      LayoutBuilder(
        builder: (context, limits) {
          final columns = limits.maxWidth >= 420 ? 3 : 2;
          const gap = 8.0;
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            children: [
              for (final (index, name) in run.puzzle.options.indexed)
                SizedBox(
                  width: (limits.maxWidth - (columns - 1) * gap) / columns - .1,
                  child: OutlinedButton(
                    onPressed: act != null && run.canApply('$index')
                        ? () => act('$index')
                        : null,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    child: Text(name),
                  ),
                ),
            ],
          );
        },
      ),
    ],
    if (run.count > 0) ...[
      const SizedBox(height: 8),
      TextButton(
        onPressed: act == null ? null : () => act(FaceNameRun.undoAction),
        child: Text(copy.faceNameUndo),
      ),
    ],
  ];
}
