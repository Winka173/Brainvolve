import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/play/play.dart';
import 'color_conflict_rules.dart';

extension ColorInkPresentation on ColorInk {
  String label(AppLocalizations copy) => switch (this) {
    ColorInk.red => copy.colorRed,
    ColorInk.blue => copy.colorBlue,
    ColorInk.green => copy.colorGreen,
    ColorInk.violet => copy.colorViolet,
  };

  IconData get shape => switch (this) {
    ColorInk.red => Icons.circle,
    ColorInk.blue => Icons.diamond,
    ColorInk.green => Icons.change_history_rounded,
    ColorInk.violet => Icons.square_rounded,
  };

  Color pigment(Brightness brightness) {
    final (light, dark) = switch (this) {
      ColorInk.red => (0xffa32139, 0xffffa8a9),
      ColorInk.blue => (0xff1551a0, 0xff9acbff),
      ColorInk.green => (0xff166646, 0xff84dba0),
      ColorInk.violet => (0xff63389a, 0xffd0aff9),
    };
    return Color(brightness == Brightness.dark ? dark : light);
  }
}

/// A colour word in the ink of another one on a card, and the colours to
/// answer with. The answers share one face, so only their words count.
class ColorConflictBoard extends StatelessWidget {
  const ColorConflictBoard({
    super.key,
    required this.prompt,
    required this.palette,
    required this.shapeCue,
    required this.onAnswer,
    this.feedback,
  });

  final ColorPrompt prompt;
  final List<ColorInk> palette;
  final bool shapeCue;
  final ValueChanged<ColorInk>? onAnswer;
  final ColorRoundResult? feedback;

  static String rule(AppLocalizations copy, ColorConflictRule rule) =>
      rule == ColorConflictRule.ink ? copy.colorMatchInk : copy.colorMatchWord;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final word = prompt.word.label(copy);
    // Cards are pale in both modes.
    final pigment = prompt.ink.pigment(Brightness.light);
    final graded = feedback;
    PieceLook look(ColorInk option) => graded == null
        ? PieceLook.idle
        : option == prompt.correct
        ? (graded.correct ? PieceLook.right : PieceLook.answer)
        : option == graded.response
        ? PieceLook.wrong
        : PieceLook.rest;
    return SampleBoard(
      height: 230,
      share: .42,
      aspect: 1.75,
      sample: Semantics(
        label: copy.colorStimulus(word, prompt.ink.label(copy)),
        liveRegion: graded == null,
        excludeSemantics: true,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (shapeCue)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 14),
                    child: Icon(
                      prompt.ink.shape,
                      key: const ValueKey('color-ink-shape'),
                      size: 44,
                      color: pigment,
                    ),
                  ),
                Flexible(child: PieceText(word, color: pigment, size: 62)),
              ],
            ),
            // The rule may change from card to card.
            PositionedDirectional(
              top: 6,
              start: 8,
              child: Icon(
                prompt.rule == ColorConflictRule.ink
                    ? Icons.palette_outlined
                    : Icons.text_fields_rounded,
                size: 30,
                color: PlayTone.onFace,
              ),
            ),
          ],
        ),
      ),
      board: PlayGrid(
        count: palette.length,
        maxAspect: .9,
        minAspect: .5,
        builder: (context, index) {
          final option = palette[index];
          final label = option.label(copy);
          return PlayPiece(
            key: ValueKey('color-answer-${option.name}'),
            order: index,
            quick: true,
            face: PlayTheme.of(context).faces.first,
            look: look(option),
            settles: option == graded?.response,
            label: label,
            onTap: onAnswer == null ? null : () => onAnswer!(option),
            content: (look, ink) => NamedFace(
              name: label,
              ink: ink,
              size: 26,
              child: Icon(
                option.shape,
                color: look == PieceLook.right || look == PieceLook.wrong
                    ? ink
                    : option.pigment(Brightness.light),
              ),
            ),
          );
        },
      ),
    );
  }
}
