import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';
import 'play_tone.dart';

/// Words on a piece: as large as fit, wrapping between words and never inside
/// one, so long languages and 200% text stay on their piece.
class PieceText extends StatelessWidget {
  const PieceText(
    this.text, {
    super.key,
    required this.color,
    this.size = 34,
    this.least = 9,
    this.pad = const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    this.direction,
    this.align = TextAlign.center,
  });

  final String text;
  final Color color;

  /// The largest and smallest size in use. The largest grows with the
  /// player's text size.
  final double size, least;
  final EdgeInsets pad;

  /// For formulas and codes that read left to right in every language.
  final TextDirection? direction;

  /// Centred on a piece, or at the start for a line beside something.
  final TextAlign align;

  /// A no-break space keeps a formula in one piece.
  static final _space = RegExp(r'[ \n\t]+');

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final width = box.maxWidth - pad.horizontal;
      final height = box.maxHeight - pad.vertical;
      if (width <= 0 || height <= 0) return const SizedBox();
      final direction = this.direction ?? Directionality.of(context);
      final base = DefaultTextStyle.of(context).style;
      TextStyle style(double size) => base.merge(
        playText(context, size, display: true, color: color, height: 1.12),
      );
      bool fits(double size) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: style(size)),
          textDirection: direction,
          textAlign: TextAlign.center,
        )..layout(maxWidth: width);
        var ok = painter.height <= height;
        // Word by word: the painter's own least width lets joined scripts
        // break inside a word.
        for (final word in ok ? text.split(_space) : const <String>[]) {
          painter
            ..text = TextSpan(text: word, style: style(size))
            ..layout();
          ok = ok && painter.width <= width;
        }
        painter.dispose();
        return ok;
      }

      var top = MediaQuery.textScalerOf(
        context,
      ).scale(size).clamp(size, size * 1.6);
      if (!fits(top)) {
        var low = least;
        while (top - low > .5) {
          final middle = (low + top) / 2;
          fits(middle) ? low = middle : top = middle;
        }
        top = low;
      }
      return Padding(
        padding: pad,
        child: Align(
          alignment: align == TextAlign.center
              ? Alignment.center
              : AlignmentDirectional.centerStart,
          child: MediaQuery.withNoTextScaling(
            child: Text(
              text,
              textAlign: align,
              textDirection: direction,
              style: style(top),
            ),
          ),
        ),
      );
    },
  );
}

/// What a screen reader hears after an answer: right or wrong first, then
/// [detail], such as the answer itself.
String saidVerdict(BuildContext context, bool right, String detail) {
  final copy = AppLocalizations.of(context);
  return '${right ? copy.languageChoiceCorrect : copy.languageChoiceIncorrect}. '
      '$detail';
}
