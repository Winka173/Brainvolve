import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/design/motion.dart';
import 'play_grid.dart';
import 'play_piece.dart';
import 'play_stimulus.dart';
import 'play_tone.dart';

/// A pair of scales: what lies on it stands on two pans over one beam, which
/// tips by [tilt] (1: the right side is heavier). The hub says how the two
/// sides compare. Left stays left in every language.
class PlayScale extends StatelessWidget {
  const PlayScale({
    super.key,
    required this.left,
    required this.right,
    this.hub = '=',
    this.tilt = 0,
    this.most = 560,
  });

  final Widget left, right;
  final String hub;
  final double tilt;

  /// The greatest width.
  final double most;

  static const double _foot = 38, _gap = 18;

  @override
  Widget build(BuildContext context) {
    final tone = PlayTheme.of(context);
    final direction = Directionality.of(context);
    Widget pan(Widget child) =>
        Directionality(textDirection: direction, child: child);
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: most),
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: tilt),
          duration: Motion.still(context)
              ? Duration.zero
              : const Duration(milliseconds: 420),
          curve: Curves.easeOutBack,
          builder: (context, value, _) => CustomPaint(
            painter: _Beam(value, tone.ink),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: Column(
                children: [
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Transform.translate(
                            offset: Offset(0, -8 * value),
                            child: pan(left),
                          ),
                        ),
                        const SizedBox(width: _gap),
                        Expanded(
                          child: Transform.translate(
                            offset: Offset(0, 8 * value),
                            child: pan(right),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    height: _foot,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: ExcludeSemantics(
                        child: Container(
                          height: 32,
                          constraints: const BoxConstraints(minWidth: 32),
                          padding: const EdgeInsets.symmetric(horizontal: 9),
                          decoration: BoxDecoration(
                            color: tone.ink,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Center(
                            widthFactor: 1,
                            child: Text(
                              hub,
                              textScaler: TextScaler.noScaling,
                              style: playText(
                                context,
                                20,
                                display: true,
                                color: tone.ground,
                                height: 1,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Beam extends CustomPainter {
  const _Beam(this.tilt, this.ink);

  final double tilt;
  final Color ink;

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = ink
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final y = size.height - PlayScale._foot + 6;
    final pan = (size.width - PlayScale._gap) / 2;
    final reach = pan * .5;
    // The plates carry what stands on them; arms run down to the hub.
    for (final side in const [-1, 1]) {
      final top = y + side * 8 * tilt;
      final x = size.width / 2 + side * (pan / 2 + PlayScale._gap / 2);
      canvas.drawLine(
        Offset(x - pan / 2 + 6, top),
        Offset(x + pan / 2 - 6, top),
        pen,
      );
      canvas.drawLine(
        Offset(x + side * (reach - pan / 2 + 8), top),
        Offset(size.width / 2, size.height - 16),
        pen,
      );
    }
  }

  @override
  bool shouldRepaint(_Beam old) => old.tilt != tilt || old.ink != ink;
}

/// Equal blocks standing on a pan: letters whose weight is asked, and dark
/// ones that show what they weigh.
class ScaleBlocks extends StatelessWidget {
  const ScaleBlocks({super.key, this.letters = const [], this.weight});

  /// Places in the alphabet, one for each block.
  final List<int> letters;
  final int? weight;

  static String letter(int index) => String.fromCharCode(65 + index);

  @override
  Widget build(BuildContext context) {
    final tone = PlayTheme.of(context);
    final blocks = [...letters.map<int?>((letter) => letter), ?weight];
    return LayoutBuilder(
      builder: (context, box) {
        const gap = 4.0;
        final count = blocks.length;
        if (count == 0) return const SizedBox();
        var side = 0.0, rows = 1;
        for (var r = 1; r <= math.min(3, count); r++) {
          final across = (count / r).ceil();
          final fit = math.min(
            (box.maxWidth - 12 - gap * (across - 1)) / across,
            (box.maxHeight - gap * r) / r,
          );
          if (fit > side + 1) (side, rows) = (fit, r);
        }
        side = side.clamp(0, 62);
        var at = 0;
        return Column(
          mainAxisAlignment: MainAxisAlignment.end,
          spacing: gap,
          children: [
            // The longest row carries the others.
            for (final n in packRows(count, rows).reversed)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                spacing: gap,
                children: [
                  for (final (offset, block)
                      in blocks.sublist(at, at += n).indexed)
                    SizedBox.square(
                      dimension: side,
                      child: () {
                        final known =
                            weight != null && at - n + offset == count - 1;
                        final face = known ? tone.ink : PlayTone.letter(block!);
                        return CustomPaint(
                          painter: SlabPainter(
                            face: face,
                            depth: side * .1,
                            radius: side * .2,
                            sink: 0,
                            outline: tone.outline,
                          ),
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              3,
                              2,
                              3,
                              side * .1 + 2,
                            ),
                            child: FigureText(
                              known ? '$weight' : letter(block!),
                              known ? tone.ground : PlayTone.onFace,
                              size: side * .62,
                            ),
                          ),
                        );
                      }(),
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}
