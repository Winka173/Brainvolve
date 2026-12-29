import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../buffered_round_input.dart';
import '../choice_run.dart';
import 'play_grid.dart';
import 'play_marks.dart';
import 'play_piece.dart';
import 'play_stimulus.dart';
import 'play_tone.dart';

/// Look, hide, answer: what the games of memory share. The pieces stay where
/// they are through all three steps and only turn over.

/// Runs [duration] once and tells [builder] when it is over; without one it
/// is over at once. A new wait begins when a duration comes back.
class PlayWait extends StatefulWidget {
  const PlayWait({super.key, required this.duration, required this.builder});

  final Duration? duration;
  final Widget Function(BuildContext context, bool over) builder;

  @override
  State<PlayWait> createState() => _PlayWaitState();
}

class _PlayWaitState extends State<PlayWait> {
  Timer? _timer;
  var _over = false;

  @override
  void initState() {
    super.initState();
    _begin();
  }

  @override
  void didUpdateWidget(PlayWait old) {
    super.didUpdateWidget(old);
    if ((old.duration == null) != (widget.duration == null)) _begin();
  }

  void _begin() {
    _timer?.cancel();
    _timer = null;
    final duration = widget.duration;
    _over = duration == null;
    if (duration != null) {
      _timer = Timer(duration, () => setState(() => _over = true));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _over);
}

/// Shows a board for [duration], counted from its first rendered frame, then
/// hides it and reports that with [hide] (kept until it can be sent). With a
/// null duration nothing is shown. The board is one widget all along, so its
/// pieces turn over in place. A new [id] is a new exposure; with a [gap] the
/// report waits that much longer.
class PlayExposure extends StatefulWidget {
  const PlayExposure({
    super.key,
    required this.duration,
    required this.hide,
    required this.builder,
    this.id,
    this.gap = Duration.zero,
  });

  final Object? id;
  final Duration gap;

  final Duration? duration;
  final VoidCallback? hide;
  final Widget Function(BuildContext context, bool shown) builder;

  @override
  State<PlayExposure> createState() => _PlayExposureState();
}

class _PlayExposureState extends State<PlayExposure> {
  Timer? _timer;
  var _shown = false, _sent = true, _waiting = false;

  /// Counts exposures, so a late callback of an older one does nothing.
  var _turn = 0;

  @override
  void initState() {
    super.initState();
    _begin();
  }

  @override
  void didUpdateWidget(PlayExposure old) {
    super.didUpdateWidget(old);
    if ((old.duration == null) != (widget.duration == null) ||
        old.id != widget.id) {
      _begin();
    } else if (!_shown && !_waiting && !_sent && widget.hide != null) {
      final turn = _turn;
      WidgetsBinding.instance.addPostFrameCallback((_) => _send(turn));
    }
  }

  void _begin() {
    _timer?.cancel();
    final turn = ++_turn;
    _shown = widget.duration != null;
    _sent = !_shown;
    _waiting = false;
    if (!_shown) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || turn != _turn) return;
      _timer = Timer(widget.duration!, () {
        setState(() => _shown = false);
        if (widget.gap == Duration.zero) {
          _send(turn);
          return;
        }
        _waiting = true;
        _timer = Timer(widget.gap, () {
          _waiting = false;
          _send(turn);
        });
      });
    });
  }

  void _send(int turn) {
    final hide = widget.hide;
    if (!mounted || turn != _turn || _sent || hide == null) return;
    _sent = true;
    hide();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _shown);
}

/// Equal pieces that show something, hide it and take answers. Give it the
/// same arguments in every step and only change [look] and [content].
class RecallGrid extends StatelessWidget {
  const RecallGrid({
    super.key,
    required this.run,
    required this.count,
    required this.look,
    this.send,
    this.columns,
    this.content,
    this.label,
    this.action,
    this.toggles = false,
    this.instant = false,
    this.settles,
    this.maxAspect = 1.2,
    this.minAspect = .78,
    this.face,
    this.faceOf,
    this.before,
    this.gaps = const {},
  });

  final RoundRun run;
  final ValueChanged<String>? send;
  final int count;

  /// Columns of a board whose places matter; they never mirror. Without
  /// them the pieces lie free, as large as fits.
  final int? columns;
  final PieceLook Function(int index) look;

  /// What is on a piece, in its ink; null leaves it blank.
  final Widget? Function(int index, PieceLook look, Color ink)? content;
  final String? Function(int index)? label;

  /// The run's action for a piece, or null where it does nothing now.
  final String? Function(int index)? action;

  /// The pieces are marked and unmarked.
  final bool toggles;

  /// Changes show from the first frame, for boards on a clock.
  final bool instant;

  /// The piece that decided the round.
  final int? settles;
  final double maxAspect, minAspect;
  final Color? face;

  /// Where the pieces differ in colour because the colour is the thing asked.
  final Color? Function(int index)? faceOf;

  /// Runs with a tap itself, before its answer is sent.
  final ValueChanged<int>? before;

  /// Places of a board with [columns] that hold no piece.
  final Set<int> gaps;

  @override
  Widget build(BuildContext context) => BufferedRoundInput(
    key: ValueKey(run.round),
    run: run,
    send: send,
    builder: (context, submit) {
      final tone = PlayTheme.of(context);
      final direction = Directionality.of(context);
      final grid = PlayGrid(
        count: count,
        columns: columns,
        maxAspect: columns == null ? maxAspect : 1,
        minAspect: columns == null ? minAspect : 1,
        maxWidth: columns == null ? 230 : 130,
        builder: (context, index) {
          if (gaps.contains(index)) return const SizedBox();
          final act = send == null && action == null
              ? null
              : action?.call(index);
          final look = this.look(index);
          return Directionality(
            textDirection: direction,
            child: PlayPiece(
              key: ValueKey('recall-$index'),
              order: columns == null ? index : 0,
              face: faceOf?.call(index) ?? face ?? tone.face(run.round),
              stays: columns != null,
              instant: instant,
              quick: instant,
              settles: settles == index,
              look: look,
              label: label?.call(index),
              selected: toggles && act != null ? look == PieceLook.lit : null,
              onTap: act == null
                  ? null
                  : () {
                      before?.call(index);
                      submit(act);
                    },
              content: (look, ink) {
                final child = content?.call(index, look, ink);
                return child == null ? null : MarkFace(look, ink, child: child);
              },
            ),
          );
        },
      );
      return columns == null
          ? grid
          : Directionality(textDirection: TextDirection.ltr, child: grid);
    },
  );
}

/// Art with colours of its own, on a piece: dark lines and pale fills.
class ArtOnPiece extends StatelessWidget {
  const ArtOnPiece(this.ink, {super.key, required this.child, this.pad = .08});

  final Color ink;
  final Widget child;
  final double pad;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Padding(
      padding: EdgeInsets.all(box.biggest.shortestSide * pad),
      child: PlayInk(
        ink,
        child: Builder(
          builder: (context) {
            final theme = Theme.of(context);
            final pale = ink == PlayTone.onFace
                ? PlayTone.plain
                : ink.withValues(alpha: .25);
            return Theme(
              data: theme.copyWith(
                colorScheme: theme.colorScheme.copyWith(
                  primaryContainer: pale,
                  secondaryContainer: pale,
                  tertiaryContainer: pale,
                ),
              ),
              child: FittedBox(child: child),
            );
          },
        ),
      ),
    ),
  );
}

/// One answered question in a [RecallReview].
typedef RecallLine = ({
  bool right,

  /// The thing that was asked about, if a picture of it helps.
  Widget? lead,
  String? title,

  /// What the player said, after a miss, and what was right.
  String? chosen,
  String answer,

  /// Where the answer came from.
  String? reason,
});

/// Several answers of one board, judged together: a tick or a cross, what
/// was chosen and what was right. Scrolls by itself when it has to.
class RecallReview extends StatelessWidget {
  const RecallReview(
    this.lines, {
    super.key,
    this.direction,
    this.largest = 24,
  });

  /// The largest text, for boards with only a few short lines.
  final double largest;

  final List<RecallLine> lines;

  /// Reading direction of the texts where it is not the app's language.
  final TextDirection? direction;

  static const _sizes = [32.0, 28.0, 24.0, 22.0, 20.0, 18.0];

  List<(String, TextStyle, TextDirection?)> _texts(
    BuildContext context,
    RecallLine line,
    double size,
  ) {
    TextStyle style(double size, FontWeight weight, double height) => playText(
      context,
      size,
      color: PlayTheme.of(context).ink,
      weight: weight,
      height: height,
    );
    return [
      if (line.title case final title?)
        (title, style(size - 1, FontWeight.w700, 1.25), direction),
      if (line.chosen case final chosen?)
        (chosen, style(size - 1, FontWeight.w600, 1.25), null),
      (line.answer, style(size, FontWeight.w800, 1.25), null),
      if (line.reason case final reason?)
        (reason, style(size - 1, FontWeight.w600, 1.35), direction),
    ];
  }

  static double _lead(double size) => 56 + (size - 18) * 5;

  /// The height of all rows at [size].
  double _natural(BuildContext context, double width, double size) {
    final painter = TextPainter(textScaler: MediaQuery.textScalerOf(context));
    final base = DefaultTextStyle.of(context).style;
    var sum = 0.0;
    for (final line in lines) {
      final room =
          width -
          _pad.horizontal -
          42 -
          (line.lead == null ? 0 : _lead(size) + 12);
      var height = 0.0;
      for (final (text, style, direction) in _texts(context, line, size)) {
        painter
          ..text = TextSpan(text: text, style: base.merge(style))
          ..textDirection = direction ?? Directionality.of(context)
          ..layout(maxWidth: math.max(1, room));
        height += painter.height + 2;
      }
      sum +=
          math.max(height, line.lead == null ? 30 : _lead(size)) +
          _pad.vertical +
          8;
    }
    painter.dispose();
    return sum;
  }

  static const _pad = EdgeInsets.fromLTRB(12, 12, 14, 12);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final width = math.min(620.0, box.maxWidth);
      // As large as all rows fit.
      final size = _sizes.firstWhere(
        (size) =>
            size <= largest && _natural(context, width, size) <= box.maxHeight,
        orElse: () => _sizes.last,
      );
      return Center(
        child: SizedBox(
          width: width,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [for (final line in lines) _row(context, line, size)],
            ),
          ),
        ),
      );
    },
  );

  Widget _row(BuildContext context, RecallLine line, double size) =>
      MergeSemantics(
        child: PlayWell(
          radius: 18,
          child: Padding(
            padding: _pad,
            child: Row(
              spacing: 12,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: line.right ? PlayTone.right : PlayTone.wrong,
                    borderRadius: BorderRadius.circular(line.right ? 15 : 8),
                  ),
                  child: SizedBox.square(
                    dimension: 30,
                    child: Center(
                      child: VerdictMark(line.right, 1, PlayTone.onVerdict, 17),
                    ),
                  ),
                ),
                if (line.lead case final lead?)
                  SizedBox.square(
                    dimension: _lead(size),
                    child: CellPiece(child: lead),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      for (final (text, style, direction) in _texts(
                        context,
                        line,
                        size,
                      ))
                        Text(text, textDirection: direction, style: style),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}
