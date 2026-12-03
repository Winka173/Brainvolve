import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'buffered_number_input.dart';
import 'exact_fraction.dart';
import 'financial_math_rules.dart';
import 'financial_math_session.dart';

class FinancialMathScreen extends StatelessWidget {
  const FinancialMathScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final FinancialMathStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      FinancialMathRun,
      FinancialMathSession,
      FinancialMathConflict
    >(
      initialSeed: initialSeed,
      title: copy.financialMathTitle,
      introduction: copy.financialMathIntro,
      resultTitle: copy.financialMathResult,
      resultSummary: (copy, run) =>
          copy.financialMathSummary(run.hits, run.roundCount),
      tierDescription: (index) {
        final tier = FinancialMathTier.values[index];
        return copy.financialMathScope(tier.rounds, tier.forms);
      },
      practice: () => FinancialMathRun(FinancialMathDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeFinancialMath,
        latest: store.latestFinancialMath,
        start: (seed, tier) => store.startFinancialMath(
          seed: seed,
          tier: FinancialMathTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveFinancialMath(session, action, activeMs: elapsed),
        saveTime: store.saveFinancialMathTime,
        discard: store.discardFinancialMath,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  FinancialMathRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final colors = Theme.of(context).colorScheme;
  final number = NumberFormat.decimalPatternDigits(
    locale: copy.localeName,
    decimalDigits: 2,
  );
  String money(int cents) =>
      copy.financialMathMoney(number.format(cents / 100));
  final question = run.question;
  final (prompt, lines, formula) = switch (question) {
    DiscountQuestion(:final price, :final percent) => (
      copy.financialMathDiscount,
      [
        copy.financialMathPrice(money(price)),
        copy.financialMathDiscountRate(percent),
      ],
      copy.financialMathDiscountFormula(money(price), percent),
    ),
    BudgetQuestion(:final budget, :final expenses) => (
      copy.financialMathBudget,
      [
        copy.financialMathBudgetAmount(money(budget)),
        copy.financialMathTransit(money(expenses[0])),
        copy.financialMathFood(money(expenses[1])),
        if (expenses.length == 3)
          copy.financialMathSupplies(money(expenses[2])),
      ],
      [money(budget), ...expenses.map(money)].join(' − '),
    ),
    InterestQuestion(:final principal, :final annualPercent, :final months) => (
      copy.financialMathInterest,
      [
        copy.financialMathDeposit(money(principal)),
        copy.financialMathAnnualRate(annualPercent),
        copy.financialMathMonths(months),
      ],
      copy.financialMathInterestFormula(
        money(principal),
        annualPercent,
        months,
      ),
    ),
    CheckoutQuestion(:final price, :final discount, :final fee) => (
      copy.financialMathCheckout,
      [
        copy.financialMathPrice(money(price)),
        copy.financialMathDiscountRate(discount),
        copy.financialMathFee(money(fee)),
      ],
      copy.financialMathCheckoutFormula(money(price), discount, money(fee)),
    ),
  };
  return [
    ChoiceHeading(prompt),
    const SizedBox(height: 7),
    DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        border: Border.all(color: colors.outlineVariant),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Padding(
        padding: const EdgeInsets.all(11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final line in lines)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(line),
              ),
          ],
        ),
      ),
    ),
    const SizedBox(height: 10),
    if (run.reviewing) ...[
      ChoiceHeading(copy.financialMathAnswer(money(question.cents))),
      if (!run.correct)
        Text(copy.financialMathSubmitted(money(run.enteredCents!))),
      const SizedBox(height: 6),
      Text(formula),
      Text(
        copy.financialMathExact(
          (question.exactCents / ExactFraction(100)).toString(),
        ),
      ),
      Text(copy.financialMathRounding),
    ] else
      _Entry(run: run, act: act),
  ];
}

class _Entry extends StatelessWidget {
  const _Entry({required this.run, required this.act});

  final FinancialMathRun run;
  final ValueChanged<String>? act;

  @override
  Widget build(BuildContext context) => BufferedNumberInput(
    run: run,
    send: act,
    builder: (context, queue) {
      final copy = AppLocalizations.of(context);
      final separator = copy.financialMathDecimal;
      VoidCallback? press(String action) =>
          act != null && run.canApply(action) ? () => queue(action) : null;
      final check = press(FinancialMathRun.checkAction);
      return CallbackShortcuts(
        bindings: {
          ...digitBindings(queue),
          const SingleActivator(LogicalKeyboardKey.period): () =>
              queue(FinancialMathRun.decimalAction),
          const SingleActivator(LogicalKeyboardKey.comma): () =>
              queue(FinancialMathRun.decimalAction),
          const SingleActivator(LogicalKeyboardKey.numpadDecimal): () =>
              queue(FinancialMathRun.decimalAction),
          const SingleActivator(LogicalKeyboardKey.backspace): () =>
              queue(FinancialMathRun.eraseAction),
          const SingleActivator(LogicalKeyboardKey.enter): ?check,
          const SingleActivator(LogicalKeyboardKey.numpadEnter): ?check,
        },
        child: Focus(
          autofocus: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(copy.financialMathRounding),
              const SizedBox(height: 7),
              Semantics(
                liveRegion: true,
                child: Text(
                  run.draft.isEmpty
                      ? copy.financialMathBlank
                      : copy.financialMathDraft(
                          run.draft.replaceFirst('.', separator),
                        ),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 5,
                runSpacing: 5,
                children: [
                  for (var digit = 0; digit < 10; digit++)
                    _Digit('$digit', press('$digit')),
                  _Digit(separator, press(FinancialMathRun.decimalAction)),
                  OutlinedButton(
                    onPressed: press(FinancialMathRun.eraseAction),
                    child: Semantics(
                      label: copy.missingNumberDelete,
                      excludeSemantics: true,
                      child: const Icon(Icons.backspace_outlined),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: check,
                child: Text(copy.financialMathCheck),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _Digit extends StatelessWidget {
  const _Digit(this.label, this.onPressed);
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      minimumSize: const Size(47, 46),
      padding: const EdgeInsets.all(6),
    ),
    child: Text(label),
  );
}
