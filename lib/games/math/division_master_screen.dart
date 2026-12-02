import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'division_master_rules.dart';
import 'division_master_session.dart';

class DivisionMasterScreen extends StatelessWidget {
  const DivisionMasterScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final DivisionMasterStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      DivisionMasterRun,
      DivisionMasterSession,
      DivisionMasterConflict
    >(
      initialSeed: initialSeed,
      title: copy.divisionMasterTitle,
      introduction: copy.divisionMasterIntro,
      resultTitle: copy.divisionMasterResult,
      resultSummary: (copy, run) => [
        copy.divisionMasterSummary(
          run.wins,
          run.roundCount,
          run.quotientsRight,
          run.skippedCount,
        ),
        if (run.totalRemainders > 0)
          copy.divisionMasterRemainderScore(
            run.remaindersRight,
            run.totalRemainders,
          ),
      ].join(' '),
      tierDescription: (index) {
        final tier = DivisionMasterTier.values[index];
        return tier.requestsRemainders
            ? copy.divisionMasterScopeMixed(tier.rounds, tier.maximumDivisor)
            : copy.divisionMasterScopeExact(tier.rounds, tier.maximumDivisor);
      },
      practice: () => DivisionMasterRun(const DivisionMasterDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeDivisionMaster,
        latest: store.latestDivisionMaster,
        start: (seed, tier) => store.startDivisionMaster(
          seed: seed,
          tier: DivisionMasterTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveDivisionMaster(session, action, activeMs: elapsed),
        saveTime: store.saveDivisionMasterTime,
        discard: store.discardDivisionMaster,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  DivisionMasterRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  final cue = run.question;
  return [
    ChoiceHeading(
      cue.requestsRemainder
          ? copy.divisionMasterPromptMixed
          : copy.divisionMasterPromptExact,
    ),
    const SizedBox(height: 9),
    Semantics(
      label: copy.divisionMasterEquation(cue.dividend, cue.divisor),
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.primaryContainer,
          border: Border.all(color: colors.primary),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Text(
            '${cue.dividend} ÷ ${cue.divisor}',
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium?.copyWith(
              color: colors.onPrimaryContainer,
            ),
          ),
        ),
      ),
    ),
    const SizedBox(height: 12),
    if (run.reviewing)
      _Review(run: run)
    else ...[
      if (cue.requestsRemainder) ...[
        Text(copy.divisionMasterPolicy(cue.divisor)),
        const SizedBox(height: 9),
      ],
      _Entry(run: run, act: act),
    ],
  ];
}

class _Review extends StatelessWidget {
  const _Review({required this.run});

  final DivisionMasterRun run;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final question = run.question;
    final expansion = question.requestsRemainder
        ? '${question.dividend} = ${question.divisor} × ${question.quotient} + ${question.remainder}'
        : '${question.dividend} = ${question.divisor} × ${question.quotient}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          question.requestsRemainder
              ? copy.divisionMasterPair(question.quotient, question.remainder)
              : copy.divisionMasterExpectedQuotient(question.quotient),
        ),
        const SizedBox(height: 6),
        Text(expansion, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 7),
        if (run.skipped)
          Text(copy.divisionMasterReviewSkip)
        else if (!run.correct) ...[
          Text(
            question.requestsRemainder
                ? copy.divisionMasterWrongBoth(run.quotient!, run.remainder!)
                : copy.divisionMasterWrongQuotient(run.quotient!),
          ),
          if (question.requestsRemainder && run.remainder! >= question.divisor)
            Text(copy.divisionMasterPolicy(question.divisor)),
        ],
      ],
    );
  }
}

class _Entry extends StatefulWidget {
  const _Entry({required this.run, required this.act});

  final DivisionMasterRun run;
  final ValueChanged<String>? act;

  @override
  State<_Entry> createState() => _EntryState();
}

class _EntryState extends State<_Entry> {
  // Each key survives the checkpoint for the preceding digit.
  final _pending = Queue<String>();
  var _scheduled = false;
  var _waiting = false;

  @override
  void didUpdateWidget(covariant _Entry oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.act != null) _waiting = false;
    _schedule();
  }

  void _queue(String action) {
    if (_pending.length >= 32) return;
    _pending.add(action);
    _schedule();
  }

  void _schedule() {
    if (_pending.isEmpty || _scheduled || _waiting || widget.act == null) {
      return;
    }
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _scheduled = false;
      final answer = widget.act;
      if (answer == null) return;
      while (_pending.isNotEmpty) {
        final action = _pending.removeFirst();
        if (!widget.run.canApply(action)) continue;
        _waiting = true;
        answer(action);
        return;
      }
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final run = widget.run;
    VoidCallback? dispatch(String action) =>
        widget.act != null && run.canApply(action)
        ? () => _queue(action)
        : null;
    final quotient = dispatch(DivisionMasterRun.quotientAction);
    final remainder = dispatch(DivisionMasterRun.remainderAction);
    final erase = dispatch(DivisionMasterRun.eraseAction);
    final check = dispatch(DivisionMasterRun.checkAction);
    return CallbackShortcuts(
      bindings: {
        for (var digit = 0; digit < 10; digit++) ...{
          SingleActivator(_digits[digit]): () => _queue('$digit'),
          SingleActivator(_keypad[digit]): () => _queue('$digit'),
        },
        const SingleActivator(LogicalKeyboardKey.keyQ): () =>
            _queue(DivisionMasterRun.quotientAction),
        if (run.question.requestsRemainder)
          const SingleActivator(LogicalKeyboardKey.keyR): () =>
              _queue(DivisionMasterRun.remainderAction),
        const SingleActivator(LogicalKeyboardKey.backspace): () =>
            _queue(DivisionMasterRun.eraseAction),
        const SingleActivator(LogicalKeyboardKey.enter): ?check,
        const SingleActivator(LogicalKeyboardKey.numpadEnter): ?check,
      },
      child: Focus(
        autofocus: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _Field(
                  title: copy.divisionMasterQuotient,
                  value: run.quotientDraft,
                  selected: run.field == DivisionField.quotient,
                  onPressed: quotient,
                ),
                if (run.question.requestsRemainder)
                  _Field(
                    title: copy.divisionMasterRemainder,
                    value: run.remainderDraft,
                    selected: run.field == DivisionField.remainder,
                    onPressed: remainder,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 5,
              children: [
                for (var digit = 0; digit < 10; digit++)
                  OutlinedButton(
                    onPressed: dispatch('$digit'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(51, 50),
                    ),
                    child: Text('$digit'),
                  ),
                TextButton(
                  onPressed: erase,
                  child: Text(copy.divisionMasterDelete),
                ),
              ],
            ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: check,
              child: Text(copy.divisionMasterCheck),
            ),
            TextButton(
              onPressed: dispatch(DivisionMasterRun.skipAction),
              child: Text(copy.divisionMasterSkip),
            ),
          ],
        ),
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.title,
    required this.value,
    required this.selected,
    required this.onPressed,
  });

  final String title;
  final String value;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final name = copy.divisionMasterField(
      title,
      value.isEmpty ? copy.divisionMasterEmpty : value,
    );
    final content = Semantics(
      label: name,
      selected: selected,
      liveRegion: selected,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(child: Text(name)),
          if (selected) ...[
            const SizedBox(width: 6),
            const Icon(Icons.edit_outlined, size: 16),
          ],
        ],
      ),
    );
    final style = OutlinedButton.styleFrom(
      minimumSize: const Size(0, 48),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
      backgroundColor: selected
          ? colors.primaryContainer
          : colors.surfaceContainerLow,
      foregroundColor: selected ? colors.onPrimaryContainer : colors.onSurface,
      disabledForegroundColor: selected
          ? colors.onPrimaryContainer
          : colors.onSurface,
      disabledBackgroundColor: selected
          ? colors.primaryContainer
          : colors.surfaceContainerLow,
      side: BorderSide(color: selected ? colors.primary : colors.outline),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      textStyle: theme.textTheme.titleSmall,
    );
    return OutlinedButton(onPressed: onPressed, style: style, child: content);
  }
}

const _digits = [
  LogicalKeyboardKey.digit0,
  LogicalKeyboardKey.digit1,
  LogicalKeyboardKey.digit2,
  LogicalKeyboardKey.digit3,
  LogicalKeyboardKey.digit4,
  LogicalKeyboardKey.digit5,
  LogicalKeyboardKey.digit6,
  LogicalKeyboardKey.digit7,
  LogicalKeyboardKey.digit8,
  LogicalKeyboardKey.digit9,
];

const _keypad = [
  LogicalKeyboardKey.numpad0,
  LogicalKeyboardKey.numpad1,
  LogicalKeyboardKey.numpad2,
  LogicalKeyboardKey.numpad3,
  LogicalKeyboardKey.numpad4,
  LogicalKeyboardKey.numpad5,
  LogicalKeyboardKey.numpad6,
  LogicalKeyboardKey.numpad7,
  LogicalKeyboardKey.numpad8,
  LogicalKeyboardKey.numpad9,
];
