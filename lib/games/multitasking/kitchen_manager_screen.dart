import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_training_screen.dart';
import 'kitchen_manager_rules.dart';
import 'kitchen_manager_session.dart';

class KitchenManagerScreen extends StatelessWidget {
  const KitchenManagerScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final KitchenManagerStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      KitchenManagerRun,
      KitchenManagerSession,
      KitchenManagerConflict
    >(
      initialSeed: initialSeed,
      title: copy.kitchenManagerTitle,
      introduction: copy.kitchenManagerIntro,
      resultTitle: copy.kitchenManagerResult,
      resultSummary: (copy, run) =>
          copy.kitchenManagerSummary(run.totalCorrect, run.roundCount),
      tierDescription: (index) {
        final tier = KitchenManagerTier.values[index];
        return copy.kitchenManagerScope(
          tier.rounds,
          tier.orders,
          tier.stations,
        );
      },
      practice: () => KitchenManagerRun(KitchenManagerDeck.practice()),
      buildBoard: (context, run, act) => [
        BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: act,
          builder: (context, submit) => _KitchenBoard(run, submit),
        ),
      ],
      actions: (
        active: store.activeKitchenManager,
        latest: store.latestKitchenManager,
        start: (seed, tier) => store.startKitchenManager(
          seed: seed,
          tier: KitchenManagerTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveKitchenManager(session, action, activeMs: elapsed),
        saveTime: store.saveKitchenManagerTime,
        discard: store.discardKitchenManager,
      ),
    );
  }
}

String stationName(int s) => String.fromCharCode(65 + s);

class _KitchenBoard extends StatelessWidget {
  const _KitchenBoard(this.run, this.submit);

  final KitchenManagerRun run;
  final ValueChanged<String> submit;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final kitchen = run.kitchen;
    final ready = run.ready;
    VoidCallback? perform(String action) =>
        run.canApply(action) ? () => submit(action) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          !run.reviewing
              ? copy.kitchenManagerPrompt
              : run.correct
              ? copy.kitchenManagerCorrect
              : copy.kitchenManagerIncorrect(run.late),
        ),
        const SizedBox(height: 4),
        Semantics(
          liveRegion: true,
          child: Text(copy.kitchenManagerStatus(run.late)),
        ),
        const SizedBox(height: 8),
        for (final (i, order) in kitchen.orders.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                alignment: AlignmentDirectional.centerStart,
                minimumSize: const Size(0, 44),
                side: BorderSide(
                  color: ready[i] > order.due
                      ? colors.error
                      : colors.outlineVariant,
                  width: ready[i] > order.due ? 2 : 1,
                ),
              ),
              onPressed: run.reviewing
                  ? null
                  : perform(KitchenManagerRun.orderAction(i)),
              child: Text(
                copy.kitchenManagerOrder(
                  i + 1,
                  order.prep,
                  order.due,
                  stationName(run.plan[i]),
                  ready[i],
                  ready[i] > order.due
                      ? copy.kitchenManagerLate
                      : copy.kitchenManagerOnTime,
                ),
              ),
            ),
          ),
        if (!run.reviewing) ...[
          Text(copy.kitchenManagerHelp(kitchen.stations)),
          if (run.exhausted) Text(copy.spatialGridLimit),
          const SizedBox(height: 6),
          FilledButton(
            onPressed: perform(KitchenManagerRun.checkAction),
            child: Text(copy.kitchenManagerCheck),
          ),
        ],
      ],
    );
  }
}
