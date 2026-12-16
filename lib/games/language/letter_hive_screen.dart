import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'letter_hive_rules.dart';
import 'letter_hive_session.dart';
import 'word_builder_rules.dart';
import 'language_choice.dart';

class LetterHiveScreen extends StatelessWidget {
  const LetterHiveScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final LetterHiveStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final language = languageForLocale(
      Localizations.localeOf(context),
      WordBoard.languages,
    );
    return ChoiceTrainingScreen<
      LetterHiveRun,
      LetterHiveSession,
      LetterHiveConflict
    >(
      initialSeed: initialSeed,
      title: copy.letterHiveTitle,
      introduction: copy.letterHiveIntro,
      resultTitle: copy.letterHiveResult,
      resultSummary: (copy, run) => copy.wordGridResultSummary(run.foundTotal),
      tierDescription: (index) {
        final tier = LetterHiveTier.values[index];
        return copy.letterHiveScope(
          tier.rounds,
          tier.goal,
          tier.minimum(language),
        );
      },
      practice: () => LetterHiveRun(
        LetterHiveDeck.practice(language),
        LetterHiveTier.starter,
      ),
      buildBoard: _board,
      actions: (
        active: store.activeLetterHive,
        latest: store.latestLetterHive,
        start: (seed, tier) => store.startLetterHive(
          seed: seed,
          tier: LetterHiveTier.values[tier],
          language: language,
        ),
        save: (session, action, elapsed) =>
            store.saveLetterHive(session, action, activeMs: elapsed),
        saveTime: store.saveLetterHiveTime,
        discard: store.discardLetterHive,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  LetterHiveRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final scheme = Theme.of(context).colorScheme;
  final hive = run.hive;
  final input = run.reviewing ? null : act;
  final found = run.found.toList()..sort();
  void send(String action) {
    if (input != null && run.canApply(action)) input(action);
  }

  Widget cell(String letter, {required bool centre}) => Semantics(
    button: true,
    label: centre
        ? copy.letterHiveCentre(letter.toUpperCase())
        : copy.wordGuessKey(letter.toUpperCase()),
    excludeSemantics: true,
    onTap: input != null && run.canApply(letter) ? () => send(letter) : null,
    child: Material(
      color: centre ? const Color(0xfffacc15) : scheme.surfaceContainerHigh,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: input != null && run.canApply(letter)
            ? () => send(letter)
            : null,
        child: SizedBox.square(
          dimension: 64,
          child: Center(
            child: Text(
              letter.toUpperCase(),
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w900,
                color: centre ? const Color(0xff1f2937) : scheme.onSurface,
              ),
            ),
          ),
        ),
      ),
    ),
  );

  return [
    ChoiceHeading(copy.wordGridFound(found.length, run.tier.goal)),
    const SizedBox(height: 4),
    Semantics(
      liveRegion: true,
      child: Text(
        run.typing.isNotEmpty
            ? copy.wordGridTrace(run.typing.join().toUpperCase())
            : switch (run.lastWord) {
                null => copy.letterHiveHint(hive.centre.toUpperCase()),
                HiveWord.accepted => copy.wordGridAccepted,
                HiveWord.tooShort => copy.wordGridTooShort(
                  run.tier.minimum(run.deck.language),
                ),
                HiveWord.noCentre => copy.letterHiveNoCentre(
                  hive.centre.toUpperCase(),
                ),
                HiveWord.repeated => copy.wordGridRepeated,
                HiveWord.unknown => copy.wordGridUnknown,
              },
      ),
    ),
    const SizedBox(height: 12),
    Focus(
      autofocus: true,
      includeSemantics: false,
      onKeyEvent: (node, event) {
        if (input == null || event is! KeyDownEvent) {
          return KeyEventResult.ignored;
        }
        final key = event.logicalKey;
        final action = key == LogicalKeyboardKey.backspace
            ? LetterHiveRun.deleteAction
            : key == LogicalKeyboardKey.enter
            ? LetterHiveRun.submitAction
            : event.character?.toLowerCase();
        if (action == null || !run.canApply(action)) {
          return KeyEventResult.ignored;
        }
        input(action);
        return KeyEventResult.handled;
      },
      child: Center(
        child: SizedBox.square(
          dimension: 220,
          child: Stack(
            children: [
              Align(child: cell(hive.centre, centre: true)),
              for (final (i, letter) in hive.outer.indexed)
                Align(
                  alignment: Alignment(
                    .72 * math.cos(math.pi / 2 + i * math.pi / 3),
                    -.72 * math.sin(math.pi / 2 + i * math.pi / 3),
                  ),
                  child: cell(letter, centre: false),
                ),
            ],
          ),
        ),
      ),
    ),
    if (!run.reviewing) ...[
      const SizedBox(height: 8),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: [
          OutlinedButton(
            onPressed: input != null && run.canApply(LetterHiveRun.deleteAction)
                ? () => send(LetterHiveRun.deleteAction)
                : null,
            child: Text(copy.wordGuessDelete),
          ),
          FilledButton(
            onPressed: input != null && run.canApply(LetterHiveRun.submitAction)
                ? () => send(LetterHiveRun.submitAction)
                : null,
            child: Text(copy.wordGuessEnter),
          ),
          TextButton(
            onPressed: input != null
                ? () => send(LetterHiveRun.finishAction)
                : null,
            child: Text(copy.wordGridFinish),
          ),
        ],
      ),
    ],
    if (found.isNotEmpty) ...[
      const SizedBox(height: 12),
      Text(copy.wordGridList(found.map((w) => w.toUpperCase()).join(' · '))),
    ],
    if (run.reviewing) ...[
      const SizedBox(height: 8),
      Text(
        copy.wordGridMissed(
          (hive.words.difference(run.found).toList()..sort())
              .take(8)
              .map((w) => w.toUpperCase())
              .join(' · '),
        ),
      ),
    ],
  ];
}
