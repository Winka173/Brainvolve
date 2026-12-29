import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/design/motion.dart';
import 'play_grid.dart';
import 'play_motion.dart';
import 'play_piece.dart';
import 'play_tone.dart';

/// What a board asks about: a picture, a row of things or a text on one
/// quiet panel. It has no thickness, so it never looks like something to
/// press. It stays put between boards and only its content leaves.
class PlayStimulus extends StatelessWidget {
  const PlayStimulus({
    super.key,
    required this.child,
    this.label,
    this.live = false,
    this.aspect = 1.6,
    this.least = 132,
    this.padding = const EdgeInsets.all(12),
    this.bare = false,
    this.corner,
  }) : text = null,
       reserve = const [],
       direction = null,
       size = null,
       reading = false;

  /// Words on the panel, as tall as they need to be. [reserve] holds other
  /// texts that may take their place, so the board does not move. [reading]
  /// is for a passage: smaller and aligned to its start.
  const PlayStimulus.text(
    String this.text, {
    super.key,
    this.reserve = const [],
    this.direction,
    this.reading = false,
    this.size,
    this.label,
  }) : child = const SizedBox(),
       live = false,
       aspect = 1,
       least = 96,
       padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
       bare = false,
       corner = null;

  final Widget child;
  final String? text;
  final List<String> reserve;
  final TextDirection? direction;
  final bool reading;

  /// Of the letters of a passage, instead of 18.
  final double? size;

  TextStyle _words(BuildContext context) {
    final more = MediaQuery.sizeOf(context).shortestSide >= 600 ? 1.3 : 1.0;
    final longest = [
      text!,
      ...reserve,
    ].fold(0, (most, words) => math.max(most, words.length));
    return reading
        ? playText(
            context,
            (size ?? 18) * more,
            weight: FontWeight.w700,
            height: 1.45,
          )
        : playText(
            context,
            more *
                (longest <= 14
                    ? 38
                    : longest <= 40
                    ? 27
                    : 21),
            display: longest <= 40,
            height: 1.25,
          );
  }

  /// The height [text] needs at [width]; null for pictures.
  /// The room for [reserve] counts only with [reserved].
  double? natural(BuildContext context, double width, {bool reserved = false}) {
    if (text == null) return null;
    final painter = TextPainter(
      textDirection: direction ?? Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    var most = 0.0;
    for (final words in [text!, if (reserved) ...reserve]) {
      painter
        ..text = TextSpan(text: words, style: _words(context))
        ..layout(maxWidth: math.max(1, width - padding.horizontal - 2));
      most = math.max(most, painter.height);
    }
    painter.dispose();
    return math.max(least, most + padding.vertical + 4);
  }

  /// Read by screen readers instead of the content.
  final String? label;

  /// Read again when [label] changes, for pictures that can be turned.
  final bool live;

  /// Width to height the content looks best at, and the least height it is
  /// readable at. PlayPick shares out the board with them.
  final double aspect, least;
  final EdgeInsets padding;

  /// Without the panel, for content that brings its own pieces.
  final bool bare;

  /// A [PlayTool] in the top corner.
  final Widget? corner;

  @override
  Widget build(BuildContext context) {
    final leaving = PlayScope.maybeOf(context)?.leaving;
    Widget inside = Padding(
      padding: bare ? EdgeInsets.zero : padding,
      child: text == null
          ? child
          : Center(
              child: SingleChildScrollView(
                child: Text(
                  text!,
                  textAlign: reading ? TextAlign.start : TextAlign.center,
                  textDirection: direction,
                  style: _words(context),
                ),
              ),
            ),
    );
    if (leaving != null) {
      inside = FadeTransition(
        opacity: ReverseAnimation(leaving),
        child: inside,
      );
    }
    if (label != null || live) {
      inside = Semantics(
        container: true,
        image: text == null,
        liveRegion: live,
        label: label,
        excludeSemantics: label != null,
        child: inside,
      );
    }
    if (corner != null) {
      inside = Stack(
        fit: StackFit.expand,
        children: [
          inside,
          PositionedDirectional(top: 8, end: 5, child: corner!),
        ],
      );
    }
    return bare ? inside : PlayWell(radius: 24, child: inside);
  }
}

/// The flat light face of things shown but not pressed.
Color playCellFace(PlayTone tone) =>
    tone.dark ? const Color(0xffe4dccb) : const Color(0xffffffff);

/// One flat cell of a [PlayStimulus].
class CellPiece extends StatelessWidget {
  const CellPiece({super.key, required this.child, this.radius = 12});

  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final tone = PlayTheme.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: playCellFace(tone),
        borderRadius: BorderRadius.circular(radius),
        border: tone.outline == null
            ? null
            : Border.all(color: tone.outline!, width: 2),
      ),
      child: PlayInk(PlayTone.onFace, child: child),
    );
  }
}

/// The place that is asked about: a question mark in a ring until [child]
/// is known, which then lands in it.
class PlayGap extends StatelessWidget {
  const PlayGap({super.key, this.child, this.radius = 12, this.face});

  final Widget? child;
  final double radius;

  /// Behind the answer once it is there.
  final Color? face;

  @override
  Widget build(BuildContext context) {
    final tone = PlayTheme.of(context);
    final shown = child;
    return LayoutBuilder(
      builder: (context, box) {
        final side = box.biggest.shortestSide;
        final ring = (side * .06).clamp(2.0, 4.0);
        return DecoratedBox(
          decoration: BoxDecoration(
            color: tone.ground,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: shown == null || tone.outline != null
                  ? tone.ink
                  : PlayTone.right,
              width: ring,
            ),
          ),
          child: shown == null
              ? Padding(
                  padding: EdgeInsets.all(ring + side * .12),
                  child: FigureText('?', tone.ink, size: side * .6),
                )
              : TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: Motion.still(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 420),
                  builder: (context, t, child) => Transform.scale(
                    scale: t >= 1 ? 1 : 1 + .5 * dropOf(t * 420, 200),
                    child: Opacity(
                      opacity: (t * 3).clamp(0.0, 1.0),
                      child: child,
                    ),
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(ring),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: face ?? playCellFace(tone),
                        borderRadius: BorderRadius.circular(
                          math.max(0, radius - ring),
                        ),
                      ),
                      child: PlayInk(PlayTone.onFace, child: shown),
                    ),
                  ),
                ),
        );
      },
    );
  }
}

/// Equal flat cells, as large as fit. The one at [gap] is asked about.
class CellRow extends StatelessWidget {
  const CellRow({
    super.key,
    required this.count,
    required this.builder,
    this.label,
    this.gap,
    this.known = false,
    this.columns,
    this.spacing = 6,
    this.square = true,
    this.maxCell = 84,
    this.pad = .1,
  });

  final int count;
  final Widget? Function(int index) builder;

  /// Read by screen readers cell by cell, where the stimulus as a whole has
  /// no label.
  final String Function(int index)? label;
  final int? gap;

  /// Whether the asked cell shows its answer.
  final bool known;
  final int? columns;
  final double spacing, maxCell;
  final bool square;

  /// Room round a cell's content, as a part of its side.
  final double pad;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final rects = packPieces(
        count,
        box.biggest,
        columns: columns,
        gap: spacing,
        minAspect: square ? 1 : .8,
        maxAspect: square ? 1 : 1.25,
        maxWidth: maxCell,
        rtl: columns == null && Directionality.of(context) == TextDirection.rtl,
      );
      final side = rects.first.shortestSide;
      final radius = (side * .2).clamp(4.0, 16.0);
      return Stack(
        children: [
          for (final (i, rect) in rects.indexed)
            Positioned.fromRect(
              rect: rect,
              child: () {
                final content = i == gap && !known
                    ? null
                    : Padding(
                        padding: EdgeInsets.all(side * pad),
                        child: builder(i),
                      );
                final cell = i == gap
                    ? PlayGap(radius: radius, child: content)
                    : CellPiece(radius: radius, child: content!);
                return label == null
                    ? cell
                    : Semantics(
                        container: true,
                        label: label!(i),
                        excludeSemantics: true,
                        child: cell,
                      );
              }(),
            ),
        ],
      );
    },
  );
}

/// "This becomes that", once or several times, as large as fits. An unknown
/// second half is asked about.
class PlayPairs extends StatelessWidget {
  const PlayPairs(this.pairs, {super.key, this.answer});

  final List<(Widget, Widget?)> pairs;

  /// Lands in the unknown place once it is known.
  final Widget? answer;

  static const double _arrow = 30, _gap = 14, _line = 8;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      var side = 0.0;
      for (var n = 1; n <= pairs.length; n++) {
        final rows = (pairs.length / n).ceil();
        final fit = math.min(
          (box.maxHeight - _line * (rows - 1)) / rows,
          ((box.maxWidth - _gap * (n - 1)) / n - _arrow) / 2,
        );
        side = math.max(side, fit);
      }
      side = side.clamp(0, 150);
      Widget cell(Widget child) => CellPiece(
        radius: side * .16,
        child: Padding(padding: EdgeInsets.all(side * .08), child: child),
      );
      return Center(
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: _gap,
          runSpacing: _line,
          children: [
            for (final (from, to) in pairs)
              SizedBox(
                width: side * 2 + _arrow - .01,
                height: side - .01,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: cell(from)),
                    const SizedBox(
                      width: _arrow,
                      child: Icon(Icons.arrow_forward_rounded, size: 24),
                    ),
                    Expanded(
                      child: to != null
                          ? cell(to)
                          : PlayGap(
                              radius: side * .16,
                              child: answer == null
                                  ? null
                                  : Padding(
                                      padding: EdgeInsets.all(side * .04),
                                      child: answer,
                                    ),
                            ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
    },
  );
}

/// A quiet row of equal buttons that change how something is looked at.
class PlayTools extends StatelessWidget {
  const PlayTools(this.tools, {super.key});

  final List<PlayTool> tools;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      for (final tool in tools)
        Flexible(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: tool.text == null ? 72 : double.infinity,
            ),
            child: tool,
          ),
        ),
    ],
  );
}

/// One of the [PlayTools]: an icon, a figure or both an icon and a [text].
class PlayTool extends StatelessWidget {
  const PlayTool({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.figure,
    this.text,
    this.selected,
    this.raised = false,
  });

  final String label;
  final IconData? icon;
  final String? figure, text;
  final bool? selected;

  /// Stands on a stimulus instead of on the ground.
  final bool raised;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tone = PlayTheme.of(context);
    final on = selected ?? false;
    final ink = on
        ? tone.onAction
        : tone.ink.withValues(alpha: onTap == null ? .5 : 1);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: tone.outline == null
          ? BorderSide.none
          : BorderSide(color: tone.outline!, width: 2),
    );
    return Semantics(
      button: true,
      enabled: onTap != null,
      selected: selected,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      child: Tooltip(
        message: text == null ? label : '',
        child: Material(
          type: MaterialType.transparency,
          // The target is a little wider than what is drawn, so a full row
          // keeps 48 on a narrow phone.
          child: InkWell(
            onTap: onTap,
            customBorder: shape,
            focusColor: tone.focus.withValues(alpha: .5),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              padding: EdgeInsets.symmetric(horizontal: text == null ? 0 : 8),
              alignment: Alignment.center,
              decoration: ShapeDecoration(
                color: on
                    ? tone.action
                    : raised
                    ? tone.ground
                    : tone.well,
                shape: shape,
              ),
              child: LayoutBuilder(
                builder: (context, box) => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null && (text == null || box.maxWidth > 110))
                      Icon(icon, size: 24, color: ink),
                    if (figure != null)
                      Text(
                        figure!,
                        textScaler: TextScaler.noScaling,
                        style: playText(context, 20, display: true, color: ink),
                      ),
                    if (text != null)
                      Flexible(
                        child: Padding(
                          padding: EdgeInsetsDirectional.only(
                            start: box.maxWidth > 110 ? 8 : 0,
                          ),
                          child: MediaQuery.withClampedTextScaling(
                            maxScaleFactor: 1.15,
                            child: Text(
                              text!,
                              maxLines: 2,
                              style: playText(
                                context,
                                14,
                                color: ink,
                                height: 1.15,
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
      ),
    );
  }
}

/// Draws painters and icons written for the app's colour scheme in one
/// [ink], so they sit on a piece in any theme.
class PlayInk extends StatelessWidget {
  const PlayInk(this.ink, {super.key, required this.child});

  final Color ink;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final base = Theme.of(context);
    final faint = ink.withValues(alpha: .22);
    return Theme(
      data: base.copyWith(
        colorScheme: base.colorScheme.copyWith(
          onSurface: ink,
          onSurfaceVariant: ink,
          primary: ink,
          secondary: ink,
          tertiary: ink,
          error: ink,
          onPrimaryContainer: ink,
          outline: ink.withValues(alpha: .7),
          outlineVariant: faint,
          surface: Colors.transparent,
          surfaceContainerLowest: Colors.transparent,
          surfaceContainerLow: Colors.transparent,
          surfaceContainer: faint,
          surfaceContainerHighest: faint,
        ),
        iconTheme: IconThemeData(color: ink),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(color: ink),
        child: child,
      ),
    );
  }
}

/// A short figure or word drawn as large as its place allows.
class FigureText extends StatelessWidget {
  const FigureText(this.text, this.ink, {super.key, this.size = 48});

  final String text;
  final Color ink;
  final double size;

  static final _letters = RegExp(r'\p{L}', unicode: true);

  @override
  Widget build(BuildContext context) => Center(
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        textAlign: TextAlign.center,
        textScaler: TextScaler.noScaling,
        // Figures and sums run left to right in every language.
        textDirection: _letters.hasMatch(text) ? null : TextDirection.ltr,
        style: playText(context, size, display: true, color: ink, height: 1.1),
      ),
    ),
  );
}
