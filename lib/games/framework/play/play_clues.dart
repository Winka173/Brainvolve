import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'play_frame.dart';
import 'play_grid.dart';
import 'play_piece.dart';
import 'play_tone.dart';

/// Clues to read on a tray, as large as they all fit; when they do not, they
/// scroll and the answers below stay where they are. The player may tick off
/// a clue that is used up: a note to themselves that the game never sees.
/// Give it a key that changes with the puzzle.
class PlayClues extends StatefulWidget {
  const PlayClues(
    this.lines, {
    super.key,
    this.marks,
    this.markLabel,
    this.direction,
    this.ticks = true,
    this.largest = 21,
    this.picked,
    this.onPick,
    this.head,
    this.said,
  });

  final List<String> lines;

  /// Whether each clue agrees with the answer that was checked.
  final List<bool>? marks;

  /// Said after a clue whose mark is false.
  final String? markLabel;

  /// Reading direction where the texts are not in the app's language.
  final TextDirection? direction;

  /// Whether clues can be ticked off.
  final bool ticks;
  final double largest;

  /// Lines the game itself has the player choose, instead of notes to
  /// oneself; [onPick] is null once they no longer count.
  final Set<int>? picked;
  final ValueChanged<int>? onPick;

  /// A few words before the clues, such as what happened.
  final String? head;

  /// The lines in full for screen readers, where they say more.
  final List<String>? said;

  @override
  State<PlayClues> createState() => _PlayCluesState();
}

class _PlayCluesState extends State<PlayClues> {
  final _done = <int>{};
  final _scroll = ScrollController();

  static const _sizes = [26.0, 23.0, 21.0, 19.0, 18.0, 17.0];
  static const _side = 14.0, _lead = 34.0;

  bool get _boxes =>
      widget.ticks || widget.marks != null || widget.picked != null;
  double get _least => _boxes && widget.ticks ? 48 : 30;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  TextStyle _style(BuildContext context, double size) =>
      playText(context, size, weight: FontWeight.w700, height: 1.28);

  double _height(BuildContext context, double width, double size) {
    final painter = TextPainter(
      textDirection: widget.direction ?? Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
    final base = DefaultTextStyle.of(context).style;
    var sum = 16.0;
    for (final line in widget.lines) {
      painter
        ..text = TextSpan(text: line, style: base.merge(_style(context, size)))
        ..layout(
          maxWidth: math.max(1, width - _side * 2 - (_boxes ? _lead : 0)),
        );
      sum += math.max(_least, painter.height + 12);
    }
    if (widget.head case final head?) {
      painter
        ..text = TextSpan(text: head, style: base.merge(_style(context, size)))
        ..layout(maxWidth: math.max(1, width - _side * 2));
      sum += painter.height + 16;
    }
    painter.dispose();
    return sum;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final width = math.min(620.0, box.maxWidth);
      final size = _sizes.firstWhere(
        (size) =>
            size <= widget.largest &&
            _height(context, width, size) <= box.maxHeight,
        orElse: () => _sizes.last,
      );
      final fits = _height(context, width, size) <= box.maxHeight + .5;
      return Center(
        child: SizedBox(
          width: width,
          child: PlayWell(
            radius: 20,
            child: Scrollbar(
              controller: _scroll,
              thumbVisibility: !fits,
              child: SingleChildScrollView(
                controller: _scroll,
                primary: false,
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.head case final head?)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(_side, 8, _side, 8),
                        child: Text(head, style: _style(context, size)),
                      ),
                    for (final (index, line) in widget.lines.indexed)
                      _row(context, index, line, size),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _row(BuildContext context, int index, String line, double size) {
    final tone = PlayTheme.of(context);
    final mark = widget.marks?[index];
    final picks = widget.picked;
    final done = mark == null && (picks ?? _done).contains(index);
    final can = picks == null
        ? widget.ticks && mark == null
        : widget.onPick != null;
    void toggle() => setState(
      () => _done.contains(index) ? _done.remove(index) : _done.add(index),
    );
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: _side, vertical: 6),
      child: Row(
        children: [
          if (_boxes)
            SizedBox(
              width: _lead,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: switch (mark) {
                      true => PlayTone.right,
                      false => PlayTone.wrong,
                      null => null,
                    },
                    border: mark == null
                        ? Border.all(
                            color: tone.ink.withValues(alpha: done ? 1 : .55),
                            width: 2,
                          )
                        : null,
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: SizedBox.square(
                    dimension: 24,
                    child: mark == null && !done
                        ? null
                        : Center(
                            child: VerdictMark(
                              mark ?? true,
                              1,
                              mark == null ? tone.ink : PlayTone.onVerdict,
                              13,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          Expanded(
            child: Text(
              line,
              textDirection: widget.direction,
              semanticsLabel: mark == false && widget.markLabel != null
                  ? '$line ${widget.markLabel}'
                  : widget.said?[index],
              style: _style(context, size).copyWith(
                color: tone.ink.withValues(
                  alpha: done && picks == null ? .72 : 1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: _least),
      child: can
          ? MergeSemantics(
              child: Semantics(
                checked: done,
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: picks == null ? toggle : () => widget.onPick!(index),
                    child: row,
                  ),
                ),
              ),
            )
          : MergeSemantics(child: row),
    );
  }
}

/// Something to read over its answers: the text takes the room left and may
/// scroll, the answers are always in view. Side by side where it is wide.
class ReadAndAnswer extends StatelessWidget {
  const ReadAndAnswer({
    super.key,
    required this.read,
    required this.answer,
    required this.answerHeight,
  });

  final Widget read, answer;

  /// What the answers need under the text.
  final double answerHeight;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      if (PlayFrame.sideways(context) ||
          box.maxWidth >= 700 && box.maxWidth > box.maxHeight * 1.2) {
        return Row(
          spacing: 16,
          children: [
            Expanded(child: read),
            Expanded(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: answerHeight * 1.3),
                  child: answer,
                ),
              ),
            ),
          ],
        );
      }
      return Column(
        spacing: 12,
        children: [
          Expanded(child: read),
          SizedBox(
            height: math.min(answerHeight, box.maxHeight * .72),
            width: math.min(620, box.maxWidth),
            child: answer,
          ),
        ],
      );
    },
  );
}
