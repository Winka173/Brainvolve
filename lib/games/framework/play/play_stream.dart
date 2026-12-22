import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/audio/haptics.dart';
import '../../../core/design/motion.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../buffered_round_input.dart';
import '../choice_training_screen.dart';
import '../timed_choice.dart';
import 'play_frame.dart';
import 'play_grid.dart';
import 'play_hud.dart';
import 'play_motion.dart';
import 'play_piece.dart';
import 'play_shelf.dart';
import 'play_stimulus.dart';
import 'play_tone.dart';

/// One item to look at and two to four answers under it, for games on a
/// clock. A new item is complete in its first frame and can be answered at
/// once; the verdict on the last one shows in the gap between item and
/// answers, where it covers neither.
class PlayStream extends StatefulWidget {
  const PlayStream({
    super.key,
    required this.item,
    required this.cue,
    required this.count,
    required this.option,
    required this.optionLabel,
    required this.onAnswer,
    this.cueLabel,
    this.pinned,
    this.last,
    this.left,
    this.onExpire,
    this.live = true,
    this.look,
    this.settles,
    this.columns,
    this.spatial = false,
    this.face,
    this.keys = const {},
    this.busy = false,
    this.empty = const CuePiece.empty(),
  });

  /// Changes with every item.
  final Object item;

  /// The item. It gets a tight box; [CuePiece] puts it on one piece.
  final Widget cue;
  final String? cueLabel;

  /// The item's place while there is none.
  final Widget empty;

  /// Stays above the item, such as the targets of this block.
  final Widget? pinned;

  final int count;
  final PieceContent Function(int index) option;
  final String Function(int index) optionLabel;

  /// Null once the item is judged on the board itself.
  final ValueChanged<int>? onAnswer;

  /// The last answer is being saved: a second tap on the same piece must not
  /// answer the next item. Keys still reach [onAnswer].
  final bool busy;

  /// The verdict on the item before this one.
  final bool? last;

  /// Time left for this item when it appears, for games with a deadline.
  final Duration? left;

  /// Called once when [left] has run out. Null while saving; it is then
  /// called as soon as saving is done.
  final VoidCallback? onExpire;

  /// False before the first item: only the empty places show.
  final bool live;

  /// For games that judge every item on the board itself.
  final PieceLook Function(int index)? look;
  final int? settles;

  /// Answers side by side; picked by [count] when null.
  final int? columns;

  /// The answers are places (left, right), so they keep their side in
  /// languages written from right to left.
  final bool spatial;

  /// The face of the answers.
  final Color? face;

  /// Keys besides 1 to [count].
  final Map<LogicalKeyboardKey, int> keys;

  @override
  State<PlayStream> createState() => _PlayStreamState();
}

class _PlayStreamState extends State<PlayStream>
    with SingleTickerProviderStateMixin {
  final _focus = FocusNode(debugLabel: 'stream');
  Timer? _timer;
  var _expired = false, _sent = false;

  /// Since the item changed; the item itself never waits for it.
  late final _since = AnimationController(
    vsync: this,
    value: 1,
    duration: const Duration(milliseconds: 620),
  );

  @override
  void initState() {
    super.initState();
    if (widget.live) _begin();
  }

  @override
  void didUpdateWidget(PlayStream old) {
    super.didUpdateWidget(old);
    if (old.item != widget.item || old.live != widget.live) {
      if (widget.live) {
        _begin();
        if (old.live && widget.last != null) {
          if (widget.last == false) Haptics.miss();
          Motion.still(context) ? _since.value = .5 : _since.forward(from: 0);
        }
      } else {
        _timer?.cancel();
        _expired = false;
      }
    } else if (old.left != null && widget.left == null) {
      // Judged on the board itself: the clock is off and the item stays.
      _timer?.cancel();
      _expired = false;
    } else if (_expired && !_sent && widget.onExpire != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _expire());
    }
  }

  /// The deadline runs from the first frame that shows the item.
  void _begin() {
    _timer?.cancel();
    _expired = _sent = false;
    final item = widget.item;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || item != widget.item) return;
      if (!_focus.hasFocus) _focus.requestFocus();
      if (widget.left case final left?) {
        _timer = Timer(left, () {
          setState(() => _expired = true);
          _expire();
        });
      }
    });
  }

  void _expire() {
    if (!mounted || !_expired || _sent || widget.onExpire == null) return;
    _sent = true;
    widget.onExpire!();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _since.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// Set until the answer has reached the game, so that a double tap in one
  /// frame does not answer the next item too.
  var _tapped = false;

  void _tap(int i) {
    if (widget.busy || _tapped || widget.onAnswer == null) return;
    _tapped = true;
    widget.onAnswer!(i);
    WidgetsBinding.instance
      ..addPostFrameCallback((_) {
        WidgetsBinding.instance
          ..addPostFrameCallback((_) => _tapped = false)
          ..ensureVisualUpdate();
      })
      ..ensureVisualUpdate();
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent ||
        !widget.live ||
        _expired ||
        widget.onAnswer == null) {
      return KeyEventResult.ignored;
    }
    final digit = int.tryParse(event.logicalKey.keyLabel);
    final at =
        widget.keys[event.logicalKey] ?? (digit == null ? -1 : digit - 1);
    if (at < 0 || at >= widget.count) return KeyEventResult.ignored;
    widget.onAnswer?.call(at);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => Focus(
    focusNode: _focus,
    includeSemantics: false,
    onKeyEvent: _key,
    child: LayoutBuilder(builder: (context, box) => _lay(context, box.biggest)),
  );

  static const double _gap = 46;

  Widget _lay(BuildContext context, Size size) {
    final n = widget.count;
    final width = math.min(size.width, 620.0);
    final left = (size.width - width) / 2;
    final columns = widget.columns ?? (n == 4 && width < 480 ? 2 : n);
    final rows = (n / columns).ceil();
    const between = 12.0;
    final pinned = widget.pinned == null
        ? 0.0
        : math.min(84.0, size.height * .2);
    final height = ((size.height - pinned - _gap) * .46 / rows - between).clamp(
      56.0,
      rows == 1 ? 150.0 : 120.0,
    );
    final answers = rows * height + (rows - 1) * between;
    final cue = math.max(
      0.0,
      math.min(size.height - pinned - answers - _gap - 8, 340.0),
    );
    // One block in the middle of the board, a little closer to the thumb.
    final top =
        math.max(0.0, size.height - pinned - cue - _gap - answers - 8) * .55;
    final w = (width - between * (columns - 1)) / columns;
    final rtl =
        !widget.spatial && Directionality.of(context) == TextDirection.rtl;
    final tone = PlayTheme.of(context);
    final face = widget.face ?? tone.faces.first;
    final radius = (math.min(w, height) * .19).clamp(10.0, 30.0);
    final live = widget.live && !_expired;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (widget.pinned case final child?)
          Positioned(
            left: left,
            top: top,
            width: width,
            height: pinned,
            child: child,
          ),
        Positioned(
          left: left,
          top: top + pinned,
          width: width,
          height: cue,
          child: live
              ? Semantics(
                  container: true,
                  liveRegion: true,
                  label: widget.cueLabel,
                  excludeSemantics: widget.cueLabel != null,
                  child: AnimatedBuilder(
                    animation: _since,
                    child: widget.cue,
                    // Whole and in place from the first frame: it only
                    // settles, so two equal items in a row read as two.
                    builder: (context, child) => Transform.scale(
                      scale:
                          1 +
                          .05 *
                              (1 -
                                  seg(
                                    _since.value * 620,
                                    0,
                                    150,
                                    Curves.easeOut,
                                  )),
                      child: child,
                    ),
                  ),
                )
              : widget.empty,
        ),
        Positioned(
          left: left,
          top: top + pinned + cue,
          width: width,
          height: _gap,
          child: Center(
            child: AnimatedBuilder(
              animation: _since,
              builder: (context, _) {
                final ms = _since.value * 620;
                final last = widget.last;
                if (last == null || !widget.live || _since.value >= 1) {
                  return const SizedBox();
                }
                return Transform.scale(
                  scale:
                      seg(ms, 0, 120, Curves.easeOutBack) *
                      (1 - seg(ms, 500, 620, Curves.easeIn)),
                  child: StreamVerdict(last),
                );
              },
            ),
          ),
        ),
        for (var i = 0; i < n; i++)
          () {
            final column = i % columns;
            final row = i ~/ columns;
            final inRow = math.min(columns, n - row * columns);
            final inset = (columns - inRow) * (w + between) / 2;
            return Positioned(
              key: ValueKey(i),
              left:
                  left +
                  inset +
                  (rtl ? inRow - 1 - column : column) * (w + between),
              top: top + pinned + cue + _gap + row * (height + between),
              width: w,
              height: height,
              child: FocusTraversalOrder(
                order: NumericFocusOrder(i.toDouble()),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: PlayWell(radius: radius),
                    ),
                    if (live)
                      PlayPiece(
                        quick: true,
                        face: face,
                        look: widget.look?.call(i) ?? PieceLook.idle,
                        settles: widget.settles == i,
                        label: widget.optionLabel(i),
                        onTap: widget.onAnswer == null
                            ? null
                            : () {
                                _tap(i);
                              },
                        content: widget.option(i),
                      ),
                  ],
                ),
              ),
            );
          }(),
      ],
    );
  }
}

/// The verdict on an item that is already gone.
class StreamVerdict extends StatelessWidget {
  const StreamVerdict(this.right, {super.key});

  final bool right;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: right ? PlayTone.right : PlayTone.wrong,
        borderRadius: BorderRadius.circular(right ? 18 : 10),
        border: PlayTheme.of(context).outline == null
            ? null
            : Border.all(color: PlayTheme.of(context).outline!, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: VerdictMark(right, 1, PlayTone.onVerdict, 22),
      ),
    ),
  );
}

/// The item of a stream on one large quiet piece. Not a button, so it has no
/// press or hover.
class CuePiece extends StatelessWidget {
  const CuePiece({
    super.key,
    required Widget this.child,
    this.face = PlayTone.plain,
    this.aspect = 1.15,
    this.most = 250,
  });

  /// The place where the item is going to be.
  const CuePiece.empty({super.key, this.aspect = 1.15, this.most = 250})
    : child = null,
      face = null;

  final Widget? child;
  final Color? face;

  /// Width against height, and the greatest height.
  final double aspect, most;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final height = math.min(
        most,
        math.min(box.maxHeight, box.maxWidth / aspect),
      );
      final radius = (height * .16).clamp(10.0, 30.0);
      final depth = (height * .06).clamp(5.0, 12.0);
      return Center(
        child: SizedBox(
          width: height * aspect,
          height: height,
          child: child == null
              ? PlayWell(radius: radius)
              : CustomPaint(
                  painter: SlabPainter(
                    face: face!,
                    depth: depth,
                    radius: radius,
                    outline: PlayTheme.of(context).outline,
                  ),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(8, 6, 8, depth + 6),
                    child: child,
                  ),
                ),
        ),
      );
    },
  );
}

/// The item of a stream that is judged where it lies, with the verdict on
/// its corner.
class JudgedCue extends StatelessWidget {
  const JudgedCue({
    super.key,
    required this.child,
    this.right,
    this.aspect = 1.15,
  });

  final Widget child;
  final bool? right;
  final double aspect;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final height = math.min(
        250.0,
        math.min(box.maxHeight, box.maxWidth / aspect),
      );
      return Center(
        child: SizedBox(
          width: height * aspect,
          height: height,
          child: Stack(
            clipBehavior: Clip.none,
            fit: StackFit.expand,
            children: [
              CuePiece(aspect: aspect, child: child),
              if (right case final right?)
                PositionedDirectional(
                  top: -4,
                  end: -8,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: right ? PlayTone.right : PlayTone.wrong,
                      borderRadius: BorderRadius.circular(right ? 22 : 12),
                      border: Border.all(
                        color: PlayTheme.of(context).ground,
                        width: 3,
                      ),
                    ),
                    child: SizedBox.square(
                      dimension: 44,
                      child: Center(
                        child: VerdictMark(right, 1, PlayTone.onVerdict, 24),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

/// What to look for in a stream, small and still above its items.
class PinnedTarget extends StatelessWidget {
  const PinnedTarget({
    super.key,
    required this.title,
    required this.label,
    required this.child,
  });

  final String title, label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    excludeSemantics: true,
    label: label,
    child: Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PlayWell(
        radius: 18,
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Center(
            child: FittedBox(
              child: Row(
                spacing: 14,
                children: [
                  Text(
                    title,
                    textScaler: TextScaler.noScaling,
                    style: playText(context, 21, display: true),
                  ),
                  SizedBox(
                    width: 70,
                    height: 58,
                    child: CellPiece(child: child),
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

/// A round or square outline round part of an item, for rules told by shape.
class CueRing extends StatelessWidget {
  const CueRing({super.key, required this.round, required this.child});

  final bool round;
  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    child: AspectRatio(
      aspectRatio: 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: round ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: round ? null : BorderRadius.circular(10),
          border: Border.all(color: PlayTone.onFace, width: 5),
        ),
        child: Padding(padding: EdgeInsets.all(round ? 12 : 6), child: child),
      ),
    ),
  );
}

/// A thick arrow filling its piece; [turns] quarter turns from up.
class ArrowMark extends StatelessWidget {
  const ArrowMark(this.turns, this.color, {super.key});

  final int turns;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.infinite, painter: _ArrowMark(turns, color));
}

class _ArrowMark extends CustomPainter {
  const _ArrowMark(this.turns, this.color);

  final int turns;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => paintArrow(
    canvas,
    size.center(Offset.zero),
    turns,
    size.shortestSide * .62,
    color,
  );

  @override
  bool shouldRepaint(_ArrowMark old) =>
      old.turns != turns || old.color != color;
}

/// The arrow of [ArrowMark], [size] long and centred on [at].
void paintArrow(Canvas canvas, Offset at, int turns, double size, Color color) {
  final join = size * .1;
  final path = Path()
    ..addPolygon([
      Offset(0, -size * .45),
      Offset(size * .43, 0),
      Offset(size * .15, 0),
      Offset(size * .15, size * .45),
      Offset(-size * .15, size * .45),
      Offset(-size * .15, 0),
      Offset(-size * .43, 0),
    ], true);
  canvas
    ..save()
    ..translate(at.dx, at.dy)
    ..rotate(turns * math.pi / 2)
    ..drawPath(path, Paint()..color = color)
    ..drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = join,
    )
    ..restore();
}

/// One small block per item of a block: tall with a tick, low with a cross,
/// a dash for what is to come. It stands where the start button was.
class StreamTrack extends StatelessWidget {
  const StreamTrack({super.key, required this.marks, required this.total});

  final List<bool> marks;
  final int total;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: TweenAnimationBuilder<double>(
      key: ValueKey(marks.length),
      tween: Tween(begin: Motion.still(context) ? 1 : 0, end: 1),
      duration: const Duration(milliseconds: 200),
      builder: (context, t, _) => CustomPaint(
        size: const Size(double.infinity, 58),
        painter: _TrackPainter(
          marks,
          total,
          t,
          PlayTheme.of(context),
          Directionality.of(context) == TextDirection.rtl,
        ),
      ),
    ),
  );
}

class _TrackPainter extends CustomPainter {
  const _TrackPainter(this.marks, this.total, this.t, this.tone, this.rtl);

  final List<bool> marks;
  final int total;
  final double t;
  final PlayTone tone;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    if (total == 0) return;
    final slot = math.min(30.0, size.width / total);
    final block = slot - math.min(5.0, slot * .22);
    final left = (size.width - slot * total) / 2;
    final floor = size.height - 12;
    for (var i = 0; i < total; i++) {
      final x = left + (rtl ? total - 1 - i : i) * slot + (slot - block) / 2;
      if (i >= marks.length) {
        canvas.drawRRect(
          RRect.fromLTRBR(
            x,
            floor - 4,
            x + block,
            floor,
            const Radius.circular(2),
          ),
          Paint()..color = tone.well,
        );
        continue;
      }
      final right = marks[i];
      final tall = right ? block * 1.35 : block * .72;
      final drop = i == marks.length - 1 ? (1 - t) * (1 - t) * 14 : 0.0;
      final rect = Rect.fromLTWH(x, floor - tall - drop, block, tall);
      final face = right ? tone.token : tone.well;
      paintSlab(canvas, rect, face, block * .14, block * .24, tone.outline);
      paintMark(
        canvas,
        rect.center - Offset(0, block * .07),
        block * (right ? .56 : .4),
        right,
        right ? PlayTone.onFace : tone.ink,
      );
    }
  }

  @override
  bool shouldRepaint(_TrackPainter old) =>
      old.marks.length != marks.length ||
      old.t != t ||
      old.total != total ||
      old.tone != tone ||
      old.rtl != rtl;
}

/// The blocks of a finished stream, large enough to read.
class StreamReview extends StatelessWidget {
  const StreamReview({super.key, required this.marks});

  final List<bool> marks;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: LayoutBuilder(
      builder: (context, box) {
        final tone = PlayTheme.of(context);
        final n = marks.length;
        final across = n <= 12
            ? 4
            : n <= 16
            ? 4
            : 5;
        final rects = packPieces(
          n,
          Size(math.min(box.maxWidth, 420), box.maxHeight - 6),
          columns: across,
          gap: 9,
          maxWidth: 78,
          maxAspect: 1,
          minAspect: .7,
          rtl: Directionality.of(context) == TextDirection.rtl,
        );
        final shift = math.max(0.0, (box.maxWidth - 420) / 2);
        return Stack(
          children: [
            for (final (i, rect) in rects.indexed)
              Positioned.fromRect(
                rect: rect.shift(Offset(shift, 0)),
                child: marks[i]
                    ? CustomPaint(
                        painter: SlabPainter(
                          face: PlayTone.pop,
                          depth: rect.height * .11,
                          radius: rect.shortestSide * .22,
                          outline: tone.outline,
                        ),
                        child: Padding(
                          padding: EdgeInsets.only(bottom: rect.height * .11),
                          child: Center(
                            child: VerdictMark(
                              true,
                              1,
                              PlayTone.onFace,
                              rect.shortestSide * .5,
                            ),
                          ),
                        ),
                      )
                    : PlayWell(
                        radius: rect.shortestSide * .22,
                        child: Center(
                          child: VerdictMark(
                            false,
                            1,
                            tone.ink,
                            rect.shortestSide * .38,
                          ),
                        ),
                      ),
              ),
          ],
        );
      },
    ),
  );
}

/// What one timed choice game shows on the shared stage.
@immutable
class StreamArt<T extends TimedTrial> {
  const StreamArt({
    required this.cue,
    required this.describe,
    required this.option,
    required this.optionLabel,
    this.pinned,
    this.columns,
    this.spatial = false,
    this.face,
    this.keys,
    this.empty = const CuePiece.empty(),
  });

  final Widget Function(BuildContext context, T item) cue;
  final Widget empty;
  final String Function(T item) describe;
  final PieceContent Function(T item, int option) option;
  final String Function(T item, int option) optionLabel;
  final Widget Function(BuildContext context, T item)? pinned;
  final int? columns;
  final bool spatial;
  final Color? face;
  final Map<LogicalKeyboardKey, int> Function(T item)? keys;
}

/// A block of rapid decisions on the play frame: the start, its items one
/// after another, and how they went. [title] is the question of an item;
/// without one the block's number stands there.
PlayRound streamRound<T extends TimedTrial>(
  BuildContext context,
  TimedChoiceRun<T> run,
  ValueChanged<String>? act,
  StreamArt<T> art, {
  String Function(T item)? title,
}) {
  final copy = AppLocalizations.of(context);
  final name = copy.timedChoiceBlock(run.round + 1, run.roundCount);
  final item = run.problem;
  final total = run.block.length;
  final marks = streamMarks(run.blockResponses);
  final keys = switch (Theme.of(context).platform) {
    TargetPlatform.windows ||
    TargetPlatform.macOS ||
    TargetPlatform.linux => copy.timedChoiceKeys(item.optionCount),
    _ => null,
  };
  final ready = PlayAsk(
    title?.call(item) ?? name,
    note: run.timed
        ? copy.timedChoiceTimedHelp(run.windowMs / 1000)
        : copy.timedChoiceUntimedHelp,
    line: keys,
  );
  // Item and answers have to be on the screen together while the clock runs.
  final brief = PlayAsk.tight(context);
  PlayAsk playing(T item) {
    final question = title?.call(item);
    // A long question that the pinned drawings already answer makes room.
    if (question == null ||
        brief && art.pinned != null && question.length > 40) {
      return PlayAsk(name, brief: brief);
    }
    return PlayAsk(question, note: brief ? null : name, brief: brief);
  }

  if (run.reviewing) {
    final right = marks.where((mark) => mark).length;
    final missed = run.blockResponses.where((r) => r.answer == null).length;
    final median = run.medianMs;
    return PlayRound(
      ask: PlayAsk(
        copy.timedChoiceReview(right, total - right - missed, missed),
        note: median != null && median > 0
            ? copy.timedChoiceMedian(median)
            : null,
      ),
      auto: false,
      minBoard: 180,
      figure: '$right/$total',
      figureLabel: copy.choiceCorrectCount(right, total),
      progress: 1,
      score: run.points,
      board: StreamReview(marks: marks),
    );
  }
  final live = run.showing;
  return PlayRound(
    ask: live ? playing(item) : ready,
    asks: [
      if (!brief || !live) ready,
      for (final other in run.block) playing(other),
    ],
    minBoard:
        (brief ? 220 : 250) +
        (item.optionCount > 3 ? 60 : 0) +
        (art.pinned == null ? 0 : 60),
    figure: '${run.index + 1}/$total',
    figureLabel: copy.timedChoicePosition(run.index + 1, total),
    progress: run.index / total,
    score: run.points,
    time: live && run.timed
        ? PlayTime(
            id: (run.round, run.index),
            total: Duration(milliseconds: run.windowMs),
            left: Duration(milliseconds: run.remainingMs),
          )
        : null,
    action: live
        ? StreamTrack(marks: marks, total: total)
        : FilledButton(
            autofocus: true,
            onPressed: act == null
                ? null
                : () => act(TimedChoiceRun.showAction),
            child: Text(copy.timedChoiceStart, textAlign: TextAlign.center),
          ),
    board: BufferedRoundInput(
      run: run,
      send: act,
      builder: (context, queue) => PlayStream(
        item: (run.round, run.index),
        live: live,
        cue: live ? art.cue(context, item) : const SizedBox(),
        cueLabel: live ? art.describe(item) : null,
        pinned: art.pinned?.call(context, item),
        count: item.optionCount,
        option: (i) => art.option(item, i),
        optionLabel: (i) => art.optionLabel(item, i),
        columns: art.columns,
        spatial: art.spatial,
        face: art.face ?? PlayTheme.of(context).face(run.round),
        keys: art.keys?.call(item) ?? const {},
        last: marks.lastOrNull,
        left: run.timed ? Duration(milliseconds: run.remainingMs) : null,
        onExpire: act == null || !run.timed
            ? null
            : () => act(TimedChoiceRun.expireAction),
        busy: act == null,
        empty: art.empty,
        onAnswer: (i) => queue(TimedChoiceRun.answerAction(i)),
      ),
    ),
  );
}

/// Right and wrong of [responses], for tracks and results.
List<bool> streamMarks(List<TimedResponse> responses) => [
  for (final item in responses) item.answer == item.expected,
];
