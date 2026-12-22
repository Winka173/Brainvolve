import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/choice_run.dart';
import '../framework/choice_training_screen.dart';
import '../framework/play/play.dart';
import 'language_choice.dart';

/// Before the first round: which language the words are in.
PlayRound contentLanguageRound(
  BuildContext context,
  ValueChanged<String>? act, {
  List<WordLanguage> languages = const [
    WordLanguage.english,
    WordLanguage.vietnamese,
  ],
}) {
  final copy = AppLocalizations.of(context);
  final suggested = languageForLocale(
    Localizations.localeOf(context),
    languages,
  );
  final order = [suggested, ...languages.where((l) => l != suggested)];
  return PlayRound(
    ask: PlayAsk(copy.languageContentPrompt, note: copy.languageContentReview),
    minBoard: PlayGrid.least(order.length),
    board: PlayGrid(
      count: order.length,
      maxAspect: 1.4,
      builder: (context, i) => PlayPiece(
        order: i,
        face: PlayTheme.of(context).face(i),
        label: ContentLanguagePicker.name(copy, order[i]),
        onTap: act == null ? null : () => act(order[i].action),
        content: (look, ink) =>
            PieceText(ContentLanguagePicker.name(copy, order[i]), color: ink),
      ),
    ),
  );
}

/// A sentence that asks for one word: choose it, or type it instead. While
/// the system keyboard is open only the sentence and the field are left, so
/// it covers nothing that is needed.
PlayRound wordAnswerRound<Q extends ChoiceQuestion>(
  BuildContext context,
  LanguageChoiceRun<Q> run,
  ValueChanged<String>? act, {
  required String title,
  required String sentence,
  required List<String> choices,
  required int answerIndex,
  required String answer,
  required String Function(String answer) reveal,
}) {
  final copy = AppLocalizations.of(context);
  final review = run.reviewing;
  final typing = !review && MediaQuery.viewInsetsOf(context).bottom > 0;
  // Words read best on wide pieces.
  final columns = choices.length == 4 ? 2 : 1;
  final need = (choices.length / columns).ceil() * 60 + 24.0;
  final ask = PlayAsk(title, brief: typing || PlayAsk.tight(context));
  final wrong = PlayAsk(title, note: reveal(answer), brief: ask.brief);
  return PlayRound(
    ask: review && !run.correct ? wrong : ask,
    asks: typing ? const [] : [ask, wrong],
    said: !review
        ? null
        : run.correct
        ? copy.languageChoiceCorrect
        : '${copy.languageChoiceIncorrect} ${reveal(answer)}',
    minBoard: typing ? 140 : need + 176,
    board: BufferedRoundInput(
      key: ValueKey(run.round),
      run: run,
      send: act,
      builder: (context, submit) => LayoutBuilder(
        builder: (context, box) => Column(
          children: [
            Expanded(
              child: Semantics(
                container: true,
                label: copy.languageWord(sentence),
                excludeSemantics: true,
                child: CuePiece(
                  aspect: 2.3,
                  most: 170,
                  child: PieceText(sentence, color: PlayTone.onFace, size: 28),
                ),
              ),
            ),
            if (!typing) ...[
              const SizedBox(height: 14),
              SizedBox(
                height: math.max(need, (box.maxHeight - 90) * .58),
                child: PlayGrid(
                  count: choices.length,
                  columns: columns,
                  maxWidth: 420,
                  minAspect: .12,
                  maxAspect: .5,
                  builder: (context, i) => PlayPiece(
                    order: i,
                    look: gradedLook(
                      i,
                      answer: answerIndex,
                      chosen: run.selected,
                      graded: review,
                    ),
                    face: PlayTheme.of(context).face(run.round),
                    settles: i == run.selected,
                    label: choices[i],
                    onTap: run.canApply(LanguageChoiceRun.answerAction(i))
                        ? () => submit(LanguageChoiceRun.answerAction(i))
                        : null,
                    content: (look, ink) =>
                        PieceText(choices[i], color: ink, size: 26),
                  ),
                ),
              ),
            ],
            const SizedBox(key: ValueKey('gap'), height: 10),
            // Its room stays once the round is judged.
            Visibility.maintain(
              key: const ValueKey('field'),
              visible: !review,
              child: TypedAnswerField(
                enabled: !review,
                answer: answer,
                submit: submit,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Said once before the game instead of over every board.
Widget contentReviewNote(BuildContext context, bool locked) => Text(
  AppLocalizations.of(context).languageContentReview,
  textAlign: TextAlign.center,
  style: Theme.of(context).textTheme.bodySmall,
);
