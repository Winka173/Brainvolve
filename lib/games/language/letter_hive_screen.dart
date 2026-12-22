import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/play/play.dart';
import '../framework/choice_training_screen.dart';
import 'letter_hive_rules.dart';
import 'letter_hive_session.dart';
import 'word_tray.dart' show WordBlocks;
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
      LetterHiveDeck.languages,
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
      playRound: _play,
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

PlayRound _play(
  BuildContext context,
  LetterHiveRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);

  final hive = run.hive;
  final review = run.reviewing;
  final found = run.found.toList()..sort();
  final missed = (hive.words.difference(run.found).toList()..sort())
      .take(8)
      .map((word) => word.toUpperCase())
      .toList();
  final centre = hive.centre.toUpperCase();
  final short = copy.wordGridTooShort(run.tier.minimum(run.deck.language));
  final say = switch (run.lastWord) {
    _ when run.typing.isNotEmpty => copy.letterHiveHint(centre),
    null => copy.letterHiveHint(centre),
    HiveWord.accepted => copy.wordGridAccepted,
    HiveWord.tooShort => short,
    HiveWord.noCentre => copy.letterHiveNoCentre(centre),
    HiveWord.repeated => copy.wordGridRepeated,
    HiveWord.unknown => copy.wordGridUnknown,
  };
  final title = copy.wordGridFound(found.length, run.tier.goal);
  final brief = PlayAsk.tight(context);
  PlayAsk ask(String note) => PlayAsk(title, note: note, brief: brief);
  final typed = run.typing.join().toUpperCase();
  VoidCallback? press(String action) =>
      act != null && run.canApply(action) ? () => act(action) : null;
  return PlayRound(
    ask: review ? PlayAsk(title, brief: brief) : ask(say),
    asks: review
        ? const []
        : [
            ask(copy.letterHiveHint(centre)),
            ask(short),
            ask(copy.letterHiveNoCentre(centre)),
            ask(copy.wordGridUnknown),
          ],
    said: review ? title : null,
    // There are words to read.
    auto: false,
    minBoard: review ? 200 : 330,
    action: Row(
      spacing: 10,
      children: [
        Expanded(
          child: FilledButton(
            onPressed: press(LetterHiveRun.submitAction),
            child: Text(copy.wordGuessEnter, textAlign: TextAlign.center),
          ),
        ),
        SizedBox(
          width: 72,
          height: 54,
          child: PlayPad(
            rows: [
              [
                PadKey(
                  icon: Icons.backspace_rounded,
                  label: copy.wordGuessDelete,
                  face: PlayTone.plain,
                  onTap: press(LetterHiveRun.deleteAction),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
    extras: Center(
      child: TextButton(
        onPressed: press(LetterHiveRun.finishAction),
        child: Text(copy.wordGridFinish, textAlign: TextAlign.center),
      ),
    ),
    board: review
        ? Center(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  WordBlocks(
                    found: true,
                    words: [for (final word in found) word.toUpperCase()],
                  ),
                  if (missed.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    Semantics(
                      label: copy.wordGridMissed(missed.join(' · ')),
                      excludeSemantics: true,
                      child: Column(
                        spacing: 10,
                        children: [
                          PlayTitle(copy.wordGridMissed('').trim(), size: 19),
                          WordBlocks(words: missed),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          )
        : BufferedRoundInput(
            run: run,
            send: act,
            builder: (context, queue) => Focus(
              key: ValueKey(run.round),
              autofocus: true,
              includeSemantics: false,
              onKeyEvent: (node, event) {
                if (event is KeyUpEvent) return KeyEventResult.ignored;
                final key = event.logicalKey;
                final enter =
                    key == LogicalKeyboardKey.enter ||
                    key == LogicalKeyboardKey.numpadEnter;
                if (enter && !node.hasPrimaryFocus) {
                  return KeyEventResult.ignored;
                }
                final letter = event.character?.toLowerCase();
                final action = key == LogicalKeyboardKey.backspace
                    ? LetterHiveRun.deleteAction
                    : enter
                    ? LetterHiveRun.submitAction
                    : letter == hive.centre || hive.outer.contains(letter)
                    ? letter
                    : null;
                if (action == null) return KeyEventResult.ignored;
                queue(action);
                return KeyEventResult.handled;
              },
              child: Column(
                spacing: 12,
                children: [
                  Semantics(
                    container: true,
                    liveRegion: true,
                    label: typed.isEmpty ? null : copy.wordGridTrace(typed),
                    excludeSemantics: true,
                    child: SizedBox(
                      height: 60,
                      width: 360,
                      child: PlayWell(
                        child: typed.isEmpty
                            ? null
                            : PieceText(
                                typed,
                                color: PlayTheme.of(context).ink,
                                size: 38,
                              ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: _Hive(
                      centre: hive.centre,
                      outer: hive.outer,
                      round: run.round,
                      onTap: queue,
                    ),
                  ),
                  if (found.isNotEmpty)
                    Semantics(
                      container: true,
                      label: copy.wordGridList(
                        found.map((word) => word.toUpperCase()).join(' · '),
                      ),
                      excludeSemantics: true,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 48),
                        child: FittedBox(
                          child: Row(
                            spacing: 8,
                            children: [
                              for (final word in found)
                                WordBlocks(words: [word.toUpperCase()]),
                            ],
                          ),
                        ),
                      ),
                    )
                  else
                    const SizedBox(height: 36),
                ],
              ),
            ),
          ),
  );
}

/// Six letters round the one every word needs.
class _Hive extends StatelessWidget {
  const _Hive({
    required this.centre,
    required this.outer,
    required this.round,
    required this.onTap,
  });

  final String centre;
  final List<String> outer;
  final int round;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final copy = AppLocalizations.of(context);
      // The distance between two letters.
      final r = math.min(
        118.0,
        math.min(box.maxWidth / 2.6, box.maxHeight / 2.86),
      );
      final side = r * .84;
      final middle = box.biggest.center(Offset.zero);
      Widget letter(String letter, Offset at, {bool needed = false}) =>
          Positioned.fromRect(
            rect: Rect.fromCenter(
              center: middle + at,
              width: side,
              height: side,
            ),
            child: PlayPiece(
              face: needed
                  ? PlayTone.pop
                  : PlayTheme.of(context).face(needed ? 0 : 1),
              label: needed
                  ? copy.letterHiveCentre(letter.toUpperCase())
                  : copy.wordGuessKey(letter.toUpperCase()),
              onTap: () => onTap(letter),
              content: (look, ink) => PieceText(
                letter.toUpperCase(),
                color: ink,
                size: 44,
                pad: EdgeInsets.zero,
              ),
            ),
          );
      return Stack(
        clipBehavior: Clip.none,
        children: [
          letter(centre, Offset.zero, needed: true),
          for (final (i, l) in outer.indexed)
            letter(
              l,
              Offset(
                r * math.cos(math.pi / 2 + i * math.pi / 3),
                -r * math.sin(math.pi / 2 + i * math.pi / 3),
              ),
            ),
        ],
      );
    },
  );
}
