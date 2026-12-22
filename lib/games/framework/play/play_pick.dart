import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../buffered_round_input.dart';
import '../choice_run.dart';
import 'play_frame.dart';
import 'play_grid.dart';
import 'play_piece.dart';
import 'play_stimulus.dart';
import 'play_tone.dart';

/// How the piece at [index] looks in a "pick one" round.
PieceLook pickLook({
  required int index,
  required int answer,
  required int? selected,
}) => selected == null
    ? PieceLook.idle
    : index == answer
    ? (index == selected ? PieceLook.right : PieceLook.answer)
    : index == selected
    ? PieceLook.wrong
    : PieceLook.rest;

/// The board of every game that asks for one of a few pieces: an optional
/// [stimulus] with the answers under it, or beside it where the space is
/// wide. The answers are pictures ([content]) or words ([text]).
class PlayPick extends StatelessWidget {
  const PlayPick({
    super.key,
    required this.run,
    required this.count,
    required this.answer,
    required this.selected,
    required this.label,
    required this.send,
    this.action,
    this.content,
    this.text,
    this.textDirection,
    this.stacked = false,
    this.columns,
    this.places,
    this.empty,
    this.arrange,
    this.tools,
    this.toolsHeight = 56,
    this.stimulus,
    this.share = .4,
    this.maxAspect = 1.2,
    this.minAspect = .78,
    this.painted = false,
    this.pad = .1,
    this.buffered = true,
  }) : assert((content == null) != (text == null));

  final RoundRun run;
  final int count, answer;
  final int? selected;

  /// What screen readers say for a piece.
  final String Function(int index) label;

  /// The run's action for a piece; its index unless given.
  final String Function(int index)? action;
  final ValueChanged<String>? send;

  /// A picture; [Color] is the ink that reads on the piece as it is now.
  final Widget Function(int index, Color ink)? content;
  final String Function(int index)? text;

  /// Reading direction of [text] where it is not the app's language.
  final TextDirection? textDirection;

  /// Wide pictures: one under another over the full width.
  final bool stacked;

  /// A fixed arrangement: a grid of [columns] on a tray whose [places] hold
  /// the index of a piece, or null for [empty].
  final int? columns;
  final List<int?>? places;
  final Widget? empty;

  /// Places the pieces by hand, by index. They do not mirror.
  final List<Rect> Function(Size space)? arrange;

  /// Buttons that look at the stimulus in another way, between it and the
  /// answers. They get the same buffered sender as the pieces.
  final Widget Function(ValueChanged<String>? send)? tools;
  final double toolsHeight;
  final PlayStimulus? stimulus;

  /// The most of the board's height the stimulus may take.
  final double share;
  final double maxAspect;

  /// Height against width; lower for contents that are wide.
  final double minAspect;

  /// The pictures have colours of their own: they sit on pale pieces, and on
  /// a pale plate once the piece turns green or red.
  final bool painted;

  /// Room round a picture, as a part of the piece's short side.
  final double pad;

  /// Keeps a tap made while the last action is still being saved.
  final bool buffered;

  static const double _gap = 16;

  /// The least height this board is usable at in [context].
  double least(BuildContext context) {
    final beside = PlayFrame.sideways(context);
    final width = beside
        ? MediaQuery.sizeOf(context).width * 6 / 11 - 24
        : math.min(780.0, MediaQuery.sizeOf(context).width - 32);
    final answers = stacked
        ? _TextPieces.stack(count).height
        : text == null
        ? columns != null
              ? PlayGrid.least(places!.length, columns: columns)
              : (count <= 4 ? 92 : PlayGrid.least(count) + 16)
        : _TextPieces.plan(context, width, [
            for (var i = 0; i < count; i++) text!(i),
          ], textDirection).height;
    return answers +
        (stimulus == null
            ? 0
            : (stimulus!.natural(context, math.min(width, 560)) ??
                      stimulus!.least) +
                  _gap) +
        (tools == null ? 0 : toolsHeight + 4);
  }

  @override
  Widget build(BuildContext context) => buffered
      ? BufferedRoundInput(
          key: ValueKey(run.round),
          run: run,
          send: send,
          builder: (context, submit) => _board(context, submit),
        )
      : _board(context, send);

  Widget _board(BuildContext context, ValueChanged<String>? submit) {
    final answers = _answers(context, submit);
    final stimulus = this.stimulus;
    if (stimulus == null) return answers;
    final tools = this.tools?.call(submit);
    return LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        final wide =
            size.width > size.height * 1.35 && size.width > 420 ||
            size.width > size.height && size.height < least(context);
        if (wide) {
          return Row(
            children: [
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: math.max(
                        stimulus.least,
                        size.width / 2 / math.min(1, stimulus.aspect),
                      ),
                    ),
                    child: Column(
                      children: [
                        Expanded(
                          child: SizedBox(
                            width: double.infinity,
                            child: stimulus,
                          ),
                        ),
                        if (tools != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: tools,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: _gap),
              Expanded(child: answers),
            ],
          );
        }
        final width = math.min(size.width, 560.0);
        final words = stimulus.natural(context, width, reserved: true);
        final beside = tools == null ? _gap : _gap + toolsHeight + 4;
        final needs = text == null
            ? 0.0
            : _TextPieces.plan(context, size.width, [
                for (var i = 0; i < count; i++) text!(i),
              ], textDirection).height;
        var height = math.max(
          stimulus.least,
          math.min(width / stimulus.aspect, size.height * share),
        );
        if (words != null) {
          // Words take what they need and a part of what is left over; texts
          // still to come get their room as long as the answers stay in view.
          final own = stimulus.natural(context, width)!;
          final free = size.height - beside - needs;
          height = math.max(
            own,
            math.min(words + math.max(0, free - words) * .3, free),
          );
        }
        // Short answers stay close to what they answer.
        final room = text == null
            ? size.height
            : math.min(
                size.height,
                height + beside + math.max(needs * 1.6, needs + 40),
              );
        final column = Column(
          children: [
            SizedBox(width: width, height: height, child: stimulus),
            if (tools != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: SizedBox(width: width, child: tools),
              ),
            const SizedBox(height: _gap),
            Expanded(child: answers),
          ],
        );
        return room == size.height
            ? column
            : Center(
                child: SizedBox(height: room, child: column),
              );
      },
    );
  }

  Widget _answers(BuildContext context, ValueChanged<String>? submit) {
    final tone = PlayTheme.of(context);
    Widget piece(int index, {bool small = false}) {
      final act = action?.call(index) ?? '$index';
      return PlayPiece(
        key: ValueKey('pick-$index'),
        order: index,
        face: painted ? PlayTone.letter(3) : tone.face(run.round),
        settles: selected == index,
        look: pickLook(index: index, answer: answer, selected: selected),
        label: label(index),
        onTap: submit != null && selected == null && run.canApply(act)
            ? () => submit(act)
            : null,
        steady: text != null,
        content: text != null
            ? (look, ink) => _Words(text!(index), look, ink, textDirection)
            : (look, ink) => _Picture(
                look: look,
                ink: ink,
                painted: painted,
                pad: pad,
                small: small,
                stacked: stacked,
                builder: (ink) => content!(index, ink),
              ),
      );
    }

    Widget fitted(int index) => LayoutBuilder(
      builder: (context, box) =>
          piece(index, small: box.biggest.shortestSide < 72),
    );
    if (arrange case final arrange?) {
      return LayoutBuilder(
        builder: (context, box) => Stack(
          clipBehavior: Clip.none,
          children: [
            for (final (i, rect) in arrange(box.biggest).indexed)
              Positioned.fromRect(rect: rect, child: fitted(i)),
          ],
        ),
      );
    }
    if (places != null) {
      // Places mean left and right, so they do not mirror; words on them do.
      final direction = Directionality.of(context);
      return Directionality(
        textDirection: TextDirection.ltr,
        child: PlayGrid(
          count: places!.length,
          columns: columns,
          maxAspect: maxAspect,
          minAspect: minAspect,
          builder: (context, slot) => switch (places![slot]) {
            final index? => Directionality(
              textDirection: direction,
              child: fitted(index),
            ),
            null => empty ?? const SizedBox(),
          },
        ),
      );
    }
    return text == null && !stacked
        ? PlayGrid(
            count: count,
            maxAspect: maxAspect,
            minAspect: minAspect,
            builder: (context, index) => fitted(index),
          )
        : _TextPieces(
            count: count,
            texts: stacked ? null : [for (var i = 0; i < count; i++) text!(i)],
            direction: textDirection,
            builder: (index) => piece(index, small: stacked),
          );
  }
}

/// Adds what [PlayPiece] leaves out on a piece under 72: the tick or the
/// cross in the corner. On a larger piece it only adds the mark of a piece
/// the player has chosen but not handed in yet.
class PieceSeal extends StatelessWidget {
  const PieceSeal({
    super.key,
    required this.look,
    required this.child,
    this.shrink = true,
  });

  final PieceLook look;
  final Widget child;

  /// Makes room for the seal.
  final bool shrink;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final verdict = switch (look) {
        PieceLook.right || PieceLook.answer => true,
        PieceLook.wrong => false,
        _ => null,
      };
      // The face is the piece less its side.
      final sealed = box.maxHeight + 8 >= 72 && box.maxWidth >= 72;
      if (look != PieceLook.lit && (verdict == null || sealed)) return child;
      return Stack(
        fit: StackFit.expand,
        children: [
          verdict != null && shrink
              ? Transform.scale(
                  scale: .82,
                  alignment: AlignmentDirectional.bottomStart.resolve(
                    Directionality.of(context),
                  ),
                  child: child,
                )
              : child,
          PositionedDirectional(
            top: 5,
            end: 5,
            child: Container(
              width: 22,
              height: 22,
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: switch (verdict) {
                  true => PlayTone.right,
                  false => PlayTone.wrong,
                  null => PlayTone.onFace,
                },
                border: Border.all(color: PlayTone.onVerdict, width: 1.5),
                borderRadius: BorderRadius.circular(verdict == false ? 6 : 11),
              ),
              child: VerdictMark(verdict != false, 1, PlayTone.onVerdict, 10),
            ),
          ),
        ],
      );
    },
  );
}

class _Picture extends StatelessWidget {
  const _Picture({
    required this.look,
    required this.ink,
    required this.painted,
    required this.pad,
    required this.small,
    required this.stacked,
    required this.builder,
  });

  final PieceLook look;
  final Color ink;
  final bool painted;
  final double pad;
  final bool small, stacked;
  final Widget Function(Color ink) builder;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final side = box.biggest.shortestSide;
      final graded = look == PieceLook.right || look == PieceLook.wrong;
      final color = painted ? PlayTone.onFace : ink;
      Widget child = Padding(
        padding: EdgeInsets.symmetric(
          vertical: side * pad,
          horizontal: stacked ? 28 : side * pad,
        ),
        child: PlayInk(color, child: builder(color)),
      );
      if (painted && graded) {
        child = Padding(
          padding: EdgeInsets.all(side * (small ? .1 : .05)),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: PlayTone.letter(3),
              borderRadius: BorderRadius.circular(side * .14),
            ),
            child: child,
          ),
        );
      } else if (painted && look == PieceLook.rest) {
        child = Opacity(opacity: .6, child: child);
      }
      return small
          ? PieceSeal(look: look, shrink: !stacked, child: child)
          : child;
    },
  );
}

class _Words extends StatelessWidget {
  const _Words(this.text, this.look, this.ink, this.direction);

  final String text;
  final PieceLook look;
  final Color ink;
  final TextDirection? direction;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Padding(
      padding: EdgeInsets.symmetric(
        horizontal: _TextPieces.side(box.maxWidth) - 3,
        vertical: 2,
      ),
      child: Center(
        child: Text(
          text,
          textAlign: TextAlign.center,
          textDirection: direction,
          style: _TextPieces.style(context, ink),
        ),
      ),
    ),
  );
}

/// Word pieces one under another, or two by two when all are short. They
/// grow with the text size.
class _TextPieces extends StatelessWidget {
  const _TextPieces({
    required this.count,
    required this.texts,
    required this.builder,
    this.direction,
  });

  final int count;

  /// Null for pictures, which need no measuring.
  final List<String>? texts;
  final TextDirection? direction;
  final Widget Function(int index) builder;

  static const double _gap = 10;

  static bool _roomy(BuildContext context) =>
      MediaQuery.sizeOf(context).shortestSide >= 600;
  static double _wide(BuildContext context) => _roomy(context) ? 660 : 520;

  static TextStyle style(BuildContext context, [Color? ink]) =>
      playText(context, _roomy(context) ? 27 : 21, color: ink, height: 1.2);

  /// Room beside the words. A wide piece holds sentences, whose first line
  /// would run under the seal.
  static double side(double width) => width > 250 ? 34 : 19;

  static ({int columns, double row, double height}) stack(int count) =>
      (columns: 1, row: 54, height: count * 54 + (count - 1) * _gap + 4);

  /// Columns, and the height of the tallest piece and of all of them.
  static ({int columns, double row, double height}) plan(
    BuildContext context,
    double width,
    List<String> texts,
    TextDirection? direction,
  ) {
    final ink = style(context);
    final painter = TextPainter(
      textDirection: direction ?? Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      textAlign: TextAlign.center,
    );
    double tallest(double width) {
      var most = 0.0;
      for (final text in texts) {
        painter
          ..text = TextSpan(text: text, style: ink)
          ..layout(maxWidth: math.max(1, width - side(width) * 2));
        most = math.max(most, painter.height);
      }
      return most;
    }

    painter
      ..text = TextSpan(text: 'M', style: ink)
      ..layout();
    final line = painter.height;
    final whole = math.min(width, _wide(context));
    final half = (whole - _gap) / 2;
    final two = texts.length.isEven && tallest(half) < line * 1.5;
    final columns = two ? 2 : 1;
    final row = math.max(73.0, tallest(two ? half : whole) + (two ? 40 : 30));
    painter.dispose();
    final rows = (texts.length / columns).ceil();
    return (
      columns: columns,
      row: row,
      height: rows * row + (rows - 1) * _gap + 4,
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final plan = texts == null
          ? stack(count)
          : _TextPieces.plan(context, box.maxWidth, texts!, direction);
      final rows = (count / plan.columns).ceil();
      final width = math.min(box.maxWidth, _wide(context));
      final piece = (width - _gap * (plan.columns - 1)) / plan.columns;
      // Taller where there is room, but still a word and not a wall.
      final height = math.max(
        plan.row,
        math.min(
          // Picture strips stay under the size at which PlayPiece adds a seal.
          texts == null
              ? 71.0
              : math.max(
                  plan.row * (_roomy(context) ? 1.6 : 1.3),
                  plan.columns == 2 ? 116.0 : 0.0,
                ),
          (box.maxHeight - 4 - _gap * (rows - 1)) / rows,
        ),
      );
      final all = rows * height + (rows - 1) * _gap;
      final left = (box.maxWidth - width) / 2;
      final top = math.max(0.0, (box.maxHeight - all) / 2);
      final rtl = Directionality.of(context) == TextDirection.rtl;
      Widget board = Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < count; i++)
            Positioned(
              key: ValueKey(i),
              left:
                  left +
                  (rtl
                          ? plan.columns - 1 - i % plan.columns
                          : i % plan.columns) *
                      (piece + _gap),
              top: top + i ~/ plan.columns * (height + _gap),
              width: piece,
              height: height,
              child: FocusTraversalOrder(
                order: NumericFocusOrder(i.toDouble()),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: PlayWell(radius: 16),
                    ),
                    builder(i),
                  ],
                ),
              ),
            ),
        ],
      );
      if (all > box.maxHeight + 1) {
        // A phone on its side: the answers scroll on their own.
        board = SingleChildScrollView(
          child: SizedBox(height: all + 4, child: board),
        );
      }
      return board;
    },
  );
}
