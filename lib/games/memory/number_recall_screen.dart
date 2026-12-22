import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'number_recall_rules.dart';
import 'number_recall_session.dart';

class NumberRecallScreen extends StatefulWidget {
  const NumberRecallScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final NumberRecallStore store;

  @override
  State<NumberRecallScreen> createState() => _NumberRecallScreenState();
}

class _NumberRecallScreenState extends State<NumberRecallScreen> {
  ({int round, String value})? _draft;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final store = widget.store;
    return ChoiceTrainingScreen<
      NumberRecallRun,
      NumberRecallSession,
      NumberRecallConflict
    >(
      initialSeed: widget.initialSeed,
      title: copy.numberRecallTitle,
      introduction: copy.numberRecallIntro,
      resultTitle: copy.numberRecallResult,
      resultSummary: (copy, run) => copy.numberRecallTotals(
        run.hits,
        run.opportunities,
        run.perfect,
        run.roundCount,
      ),
      tierDescription: (index) {
        final tier = NumberRecallTier.values[index];
        return copy.numberRecallScope(tier.rounds, tier.shortest, tier.longest);
      },
      practice: () {
        _draft = null;
        return NumberRecallRun(const NumberRecallDeck.practice());
      },
      playRound: _play,
      actions: (
        active: store.activeNumberRecall,
        latest: store.latestNumberRecall,
        start: (seed, tier) {
          _draft = null;
          return store.startNumberRecall(
            seed: seed,
            tier: NumberRecallTier.values[tier],
          );
        },
        save: (session, action, elapsed) =>
            store.saveNumberRecall(session, action, activeMs: elapsed),
        saveTime: store.saveNumberRecallTime,
        discard: store.discardNumberRecall,
      ),
    );
  }

  PlayRound _play(
    BuildContext context,
    NumberRecallRun run,
    ValueChanged<String>? act,
  ) {
    final copy = AppLocalizations.of(context);
    final length = run.digits.length;
    final study = PlayAsk(
      copy.numberRecallStudy,
      note: copy.numberRecallExposure,
    );
    final enter = PlayAsk(
      copy.numberRecallEnter,
      note: copy.numberRecallLength(length),
    );
    final asks = [study, enter];
    const least = 290.0;
    switch (run.phase) {
      case NumberRecallPhase.study:
        final groups = NumberRecallDeck.groups(run.digits);
        return PlayRound(
          ask: study,
          asks: asks,
          minBoard: least,
          board: PlayExposure(
            id: run.round,
            duration: run.deck.exposure,
            hide: act == null ? null : () => act(NumberRecallRun.hideAction),
            builder: (context, shown) => SequenceCue(
              shown: shown,
              aspect: 1.5,
              label: copy.numberRecallCue(
                groups.map((group) => group.split('').join(' ')).join(', '),
              ),
              child: Column(
                children: [
                  // One line for each group, as they are to be remembered.
                  for (final group in groups)
                    Expanded(
                      child: PieceText(
                        group,
                        color: PlayTone.onFace,
                        size: 84,
                        direction: TextDirection.ltr,
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      case NumberRecallPhase.entry:
        final draft = _draft?.round == run.round ? _draft!.value : '';
        final full = draft.length == length;
        void type(String action) {
          if (action == _erase) {
            if (draft.isEmpty) return;
            _write(run.round, draft.substring(0, draft.length - 1));
          } else if (action == _check) {
            if (full) act?.call(draft);
          } else if (!full) {
            _write(run.round, draft + action);
          }
        }
        return PlayRound(
          ask: enter,
          asks: asks,
          minBoard: least,
          board: NumberStage(
            run: run,
            send: act,
            type: type,
            erase: _erase,
            eraseLabel: copy.divisionMasterDelete,
            check: _check,
            can: (action) =>
                act != null &&
                (action == _erase
                    ? draft.isNotEmpty
                    : action == _check
                    ? full
                    : !full),
            slots: [
              TypeSlot(
                text: draft,
                label:
                    '${copy.numberRecallInput}: ${draft.split('').join(' ')}',
              ),
            ],
          ),
          action: FilledButton(
            onPressed: act != null && full ? () => act(draft) : null,
            child: Text(copy.numberRecallCheck),
          ),
        );
      case NumberRecallPhase.review:
        final grade = copy.numberRecallGrade(run.currentHits, length);
        final given = run.answer!;
        SequenceRow row(String digits, {bool judged = false}) => SequenceRow(
          length: length,
          direction: TextDirection.ltr,
          items: [
            for (var i = 0; i < length; i++)
              (
                content: (ink) => PieceText(digits[i], color: ink, size: 30),
                label: digits[i],
                face: null,
                look: judged
                    ? placeLook(digits[i] == run.digits[i])
                    : PieceLook.idle,
              ),
          ],
        );
        return PlayRound(
          ask: PlayAsk(grade),
          said: saidVerdict(
            context,
            run.correct,
            '$grade. ${copy.numberRecallExpected(run.digits.split('').join(' '))}',
          ),
          minBoard: least,
          board: SequenceReview([
            (copy.numberRecallExpected(_grouped(run.digits)), row(run.digits)),
            (
              copy.numberRecallEntered(_grouped(given)),
              row(given, judged: true),
            ),
          ]),
        );
    }
  }

  static const _erase = 'erase', _check = 'check';

  void _write(int round, String value) =>
      setState(() => _draft = (round: round, value: value));
}

String _grouped(String value) => NumberRecallDeck.groups(value).join(' · ');
