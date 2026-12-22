import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/play/play.dart';
import '../framework/choice_training_screen.dart';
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  FinancialMathRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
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

  final review = run.reviewing;
  final separator = copy.financialMathDecimal;
  final draft = run.draft.replaceFirst('.', separator);
  final large = MediaQuery.textScalerOf(context).scale(1) > 1.3;
  return PlayRound(
    ask: PlayAsk(prompt, note: copy.financialMathRounding, brief: large),
    said: review
        ? saidVerdict(
            context,
            run.correct,
            copy.financialMathAnswer(money(question.cents)),
          )
        : null,
    minBoard: NumberStage.least() + (lines.length > 3 ? 24 : 0),
    action: FilledButton(
      onPressed: act != null && run.canApply(FinancialMathRun.checkAction)
          ? () => act(FinancialMathRun.checkAction)
          : null,
      child: Text(copy.financialMathCheck, textAlign: TextAlign.center),
    ),
    board: NumberStage(
      run: run,
      send: act,
      can: run.canApply,
      face: PlayTheme.of(context).face(run.round),
      cue: CueLines(lines),
      slots: [
        TypeSlot(
          text: review && !run.correct
              ? number.format(run.enteredCents! / 100)
              : draft,
          label: draft.isEmpty
              ? copy.financialMathBlank
              : copy.financialMathDraft(draft),
          active: !review,
          right: review ? run.correct : null,
          answer: number.format(question.cents / 100),
        ),
      ],
      erase: FinancialMathRun.eraseAction,
      eraseLabel: copy.missingNumberDelete,
      check: FinancialMathRun.checkAction,
      extra: (
        action: FinancialMathRun.decimalAction,
        text: separator,
        label: copy.percentageChallengeDecimal,
        keys: {
          LogicalKeyboardKey.period,
          LogicalKeyboardKey.comma,
          LogicalKeyboardKey.numpadDecimal,
        },
      ),
      review: review && !run.correct
          ? SingleChildScrollView(
              child: PlayLines([
                formula,
                copy.financialMathAnswer(money(question.cents)),
                copy.financialMathSubmitted(money(run.enteredCents!)),
                copy.financialMathExact(
                  (question.exactCents / ExactFraction(100)).toString(),
                ),
                copy.financialMathRounding,
              ]),
            )
          : null,
    ),
  );
}
