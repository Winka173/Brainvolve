import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../../../core/audio/haptics.dart';
import '../../../core/design/cognivia_theme.dart';
import '../../../core/design/motion.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'play_hud.dart';
import 'play_motion.dart';
import 'play_piece.dart';
import 'play_shelf.dart';
import 'play_tone.dart';

/// What the player is asked, above the board. [note] is a smaller line under
/// it and [line] a second one, for something that changes while playing.
@immutable
class PlayAsk {
  const PlayAsk(this.title, {this.note, this.line, this.brief = false});

  final String title;
  final String? note, line;

  /// Stays small at large text sizes, for boards on a clock that must not be
  /// pushed off the screen by their question.
  final bool brief;

  /// Text is so large that a timed board has to use [brief].
  static bool tight(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(1) > 1.3;
}

/// How a graded board is left. With [auto] a right answer moves on by itself
/// after its verdict; otherwise, and after a wrong answer, a button with
/// [label] waits. [go] is null while the game cannot move on yet.
@immutable
class PlayNext {
  const PlayNext({required this.label, required this.go, this.auto = true});

  final String label;
  final VoidCallback? go;
  final bool auto;
}

/// The frame round every board: HUD, question, board, one action and the
/// shelf of finished rounds. It owns the verdict's timeline; the game only
/// says what the state is. See docs/GAME_PLAY_UI.md.
class PlayFrame extends StatefulWidget {
  const PlayFrame({
    super.key,
    required this.round,
    required this.hud,
    required this.ask,
    required this.board,
    this.asks = const [],
    this.minBoard = 200,
    this.boardPad = 16,
    this.verdict,
    this.said,
    this.marks = const [],
    this.total = 0,
    this.quiet = false,
    this.action,
    this.extras,
    this.next,
    this.hold = 900,
    this.notice,
  });

  /// Changes with every new board.
  final Object round;
  final PlayHud hud;
  final PlayAsk ask;

  /// Everything [ask] may turn into on this board, so its room is kept and
  /// the board never moves.
  final List<PlayAsk> asks;
  final Widget board;

  /// Below this height the question and the board scroll together.
  final double minBoard;

  /// Room beside the board on a phone; less for grids of many small cells.
  final double boardPad;

  /// Null while playing.
  final bool? verdict;

  /// The verdict in words, for screen readers.
  final String? said;

  /// Finished rounds, the one being judged included, and how many there are.
  final List<bool> marks;
  final int total;

  /// Hides the shelf but keeps its room, while a reaction is measured.
  final bool quiet;

  /// The board's own main button, and quieter ones under it.
  final Widget? action, extras;
  final PlayNext? next;

  /// How long a right answer stays, in milliseconds.
  final double hold;

  /// Storage trouble or another message above the question.
  final Widget? notice;

  /// A phone on its side: question and board stand next to each other.
  static bool sideways(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return size.height < 500 && size.width > size.height;
  }

  @override
  State<PlayFrame> createState() => _PlayFrameState();
}

class _PlayFrameState extends State<PlayFrame> with TickerProviderStateMixin {
  late final _verdict = AnimationController(vsync: this, value: 1);
  late final _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  late final _leave = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
  );
  final _shelf = GlobalKey();
  final _scroll = ScrollController();
  final _next = FocusNode(debugLabel: 'next');
  Offset? _answeredAt;

  /// The verdict was already there when this frame opened (after a pause),
  /// so the player moves on by hand.
  var _byHand = false;

  /// Ready to go on, waiting for the game to allow it.
  var _due = false;

  bool get _still => Motion.still(context);
  bool get _auto =>
      widget.verdict == true &&
      widget.next?.auto == true &&
      !_byHand &&
      !MediaQuery.accessibleNavigationOf(context);

  double _sinceVerdict() => _still || _verdict.isCompleted
      ? settled
      : _verdict.value * _verdict.duration!.inMilliseconds;
  double _sinceEnter() =>
      _still || _enter.isCompleted ? settled : _enter.value * 700;

  int get _streak => PlayShelf.streakOf(widget.marks);
  bool get _moment =>
      widget.verdict == true &&
      isStreakMoment(_streak) &&
      Motion.celebrate(context);

  @override
  void initState() {
    super.initState();
    _byHand = widget.verdict != null;
    _verdict.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted && _auto) _goOn();
    });
    HardwareKeyboard.instance.addHandler(_key);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_enter.value == 0 && !_enter.isAnimating) {
      _still ? _enter.value = 1 : _enter.forward();
    }
  }

  @override
  void didUpdateWidget(PlayFrame old) {
    super.didUpdateWidget(old);
    if (old.round != widget.round ||
        (old.verdict != null && widget.verdict == null)) {
      _byHand = false;
      _due = false;
      _answeredAt = null;
      _leave.value = 0;
      _verdict.value = 1;
      _still ? _enter.value = 1 : _enter.forward(from: 0);
      if (_scroll.hasClients) _scroll.jumpTo(0);
    }
    if (old.verdict == null && widget.verdict != null) {
      widget.verdict! ? Haptics.success() : Haptics.miss();
      final hold = _moment ? math.max(widget.hold, 1750.0) : widget.hold;
      _verdict
        ..duration = Duration(milliseconds: _auto ? hold.round() : 1400)
        ..forward(from: 0);
      // The board that was played on lets the keyboard go.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _next.context != null) _next.requestFocus();
      });
    } else if (widget.notice != null && _leave.value > 0) {
      // Moving on failed: bring the graded board back.
      _leave.value = 0;
      _due = false;
      _byHand = true;
    } else if (_due && widget.next?.go != null) {
      _due = false;
      final go = widget.next!.go!;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) go();
      });
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_key);
    _verdict.dispose();
    _enter.dispose();
    _leave.dispose();
    _scroll.dispose();
    _next.dispose();
    super.dispose();
  }

  /// Clears the board first and tells the game after, so no clock of the
  /// next board runs during the animation.
  Future<void> _goOn() async {
    if (_leave.isAnimating || _due || widget.next == null) return;
    _verdict.stop();
    if (_still) {
      _finish();
      return;
    }
    await _leave.forward(from: 0).orCancel.catchError((Object _) {});
    if (mounted && _leave.isCompleted) _finish();
  }

  void _finish() {
    final go = widget.next?.go;
    go == null ? _due = true : go();
  }

  bool _skip() {
    if (!_auto || !_verdict.isAnimating || _leave.isAnimating) return false;
    if (_verdict.value * _verdict.duration!.inMilliseconds < 140) return false;
    _goOn();
    return true;
  }

  bool _key(KeyEvent event) =>
      event is KeyDownEvent &&
      (event.logicalKey == LogicalKeyboardKey.enter ||
          event.logicalKey == LogicalKeyboardKey.space) &&
      mounted &&
      ModalRoute.of(context)?.isCurrent != false &&
      _skip();

  Offset? _shelfStart() {
    final box = _shelf.currentContext?.findRenderObject();
    final at = _answeredAt;
    return at != null && box is RenderBox && box.hasSize
        ? box.globalToLocal(at)
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final tone = PlayTheme.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: playOverlay(tone),
      child: Scaffold(
        backgroundColor: tone.ground,
        body: PlayScope(
          round: widget.round,
          leaving: _leave,
          onAnswered: (at) => _answeredAt = at,
          child: SafeArea(
            child: FocusTraversalGroup(
              child: PlayFrame.sideways(context)
                  ? _beside(context)
                  : _stacked(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _narrow(Widget child, {double pad = 16}) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 620),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: pad),
        child: SizedBox(width: double.infinity, child: child),
      ),
    ),
  );

  Widget _stacked(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final scale = MediaQuery.textScalerOf(context).scale(1);
    // Little room: the quieter buttons scroll with the board.
    final below = widget.extras != null && (size.height < 700 || scale > 1.3);
    final shelf =
        widget.total > 1 &&
        widget.total <= PlayShelf.most &&
        // Room for a system keyboard.
        MediaQuery.viewInsetsOf(context).bottom == 0 &&
        size.height >=
            (scale > 1.5
                ? 760
                : widget.extras != null
                ? 700
                : 560);
    return Column(
      children: [
        _narrow(widget.hud, pad: 8),
        Expanded(
          child: _skippable(
            LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                controller: _scroll,
                physics: const ClampingScrollPhysics(),
                child: _Fill(
                  height: box.maxHeight,
                  least: widget.minBoard,
                  children: [
                    _narrow(_question(context)),
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 780),
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: widget.boardPad,
                          ),
                          child: RepaintBoundary(child: widget.board),
                        ),
                      ),
                    ),
                    if (below) _narrow(_extras()),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        _narrow(_actions(context, extras: !below)),
        if (shelf)
          Visibility.maintain(
            visible: !widget.quiet,
            child: _narrow(
              RepaintBoundary(
                child: PlayShelf(
                  key: _shelf,
                  marks: widget.marks,
                  total: widget.total,
                  verdict: widget.verdict,
                  sinceVerdict: _sinceVerdict,
                  sinceEnter: _sinceEnter,
                  clock: Listenable.merge([_verdict, _enter]),
                  from: _shelfStart,
                ),
              ),
              pad: 0,
            ),
          )
        else
          const SizedBox(height: 12),
      ],
    );
  }

  Widget _beside(BuildContext context) {
    final below =
        widget.extras != null &&
        MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return Row(
      children: [
        Expanded(
          flex: 5,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: widget.hud,
              ),
              Expanded(
                child: _skippable(
                  Center(
                    child: SingleChildScrollView(
                      controller: _scroll,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        children: [_question(context), if (below) _extras()],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                child: _actions(context, extras: !below),
              ),
            ],
          ),
        ),
        Expanded(
          flex: 6,
          child: _skippable(
            Padding(
              padding: const EdgeInsets.all(12),
              child: RepaintBoundary(child: widget.board),
            ),
          ),
        ),
      ],
    );
  }

  /// A tap during a right answer's verdict goes straight on.
  Widget _skippable(Widget child) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerUp: (_) => _skip(),
    child: child,
  );

  Widget _question(BuildContext context) {
    final asks = {widget.ask, ...widget.asks};
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 8, 0, 18),
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          // Holds the room of the tallest text this board may show.
          for (final ask in asks)
            if (ask != widget.ask)
              Visibility.maintain(
                visible: false,
                child: ExcludeSemantics(child: _AskText(ask, ghost: true)),
              ),
          AnimatedBuilder(
            animation: _verdict,
            child: _AskText(widget.ask),
            builder: (context, child) => Visibility.maintain(
              visible: !_moment || _sinceVerdict() < streakLockMs + 60,
              child: child!,
            ),
          ),
          if (widget.said case final said?)
            Positioned(
              child: Semantics(
                container: true,
                liveRegion: true,
                label: said,
                child: const SizedBox.square(dimension: 1),
              ),
            ),
          if (_moment)
            Positioned.fill(
              child: _StreakTile(
                streak: _streak,
                since: () => _sinceVerdict() - streakLockMs,
                clock: _verdict,
                leaving: _leave,
              ),
            ),
        ],
      ),
    );
  }

  /// The quieter buttons; once a board is judged only their room is left.
  Widget _extras() => Visibility(
    visible: widget.verdict == null,
    maintainSize: true,
    maintainAnimation: true,
    maintainState: true,
    child: SizedBox(width: double.infinity, child: widget.extras),
  );

  Widget _actions(BuildContext context, {bool extras = true}) {
    final next = widget.next;
    final waits = widget.verdict != null && next != null && !_auto;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 54),
      child: Stack(
        children: [
          // Keeps the board still when the button to come has a longer label.
          if (next != null && !waits)
            Visibility.maintain(
              visible: false,
              child: ExcludeSemantics(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 12,
                  ),
                  child: Center(
                    heightFactor: 1,
                    child: MediaQuery.withClampedTextScaling(
                      maxScaleFactor: 1.5,
                      child: Builder(
                        builder: (context) => _GhostText(
                          next.label,
                          bvButtonLabel(Theme.of(context).textTheme),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (waits)
                FilledButton(
                  autofocus: true,
                  focusNode: _next,
                  onPressed: next.go == null ? null : _goOn,
                  child: Text(next.label, textAlign: TextAlign.center),
                )
              else
                ?widget.action,
              if (widget.extras != null && extras)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: _extras(),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A column whose second child takes the height the others leave in [height],
/// but never less than [least]; past that the column grows and scrolls.
class _Fill extends MultiChildRenderObjectWidget {
  const _Fill({
    required this.height,
    required this.least,
    required super.children,
  });

  final double height, least;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderFill(height, least);

  @override
  void updateRenderObject(BuildContext context, _RenderFill renderObject) =>
      renderObject.update(height, least);
}

class _FillData extends ContainerBoxParentData<RenderBox> {}

class _RenderFill extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _FillData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _FillData> {
  _RenderFill(this._height, this._least);

  double _height, _least;

  void update(double height, double least) {
    if (height == _height && least == _least) return;
    _height = height;
    _least = least;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _FillData) child.parentData = _FillData();
  }

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final free = BoxConstraints.tightFor(width: width);
    final children = getChildrenAsList();
    var rest = _height;
    for (final (i, child) in children.indexed) {
      if (i == 1) continue;
      child.layout(free, parentUsesSize: true);
      rest -= child.size.height;
    }
    children[1].layout(
      BoxConstraints.tightFor(width: width, height: math.max(_least, rest)),
      parentUsesSize: true,
    );
    var y = 0.0;
    for (final child in children) {
      (child.parentData! as _FillData).offset = Offset(0, y);
      y += child.size.height;
    }
    size = constraints.constrain(Size(width, y));
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

/// System bar icons that suit the ground.
SystemUiOverlayStyle playOverlay(PlayTone tone) =>
    (tone.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
        .copyWith(statusBarColor: Colors.transparent);

class _AskText extends StatelessWidget {
  const _AskText(this.ask, {this.ghost = false});

  final PlayAsk ask;

  /// Only takes up room; tools and tests that look for text do not see it.
  final bool ghost;

  @override
  Widget build(BuildContext context) {
    final roomy = MediaQuery.sizeOf(context).shortestSide >= 600;
    var size =
        (ask.brief || ask.title.length > 60
            ? 21.0
            : ask.title.length > 27
            ? 25.0
            : 30.0) +
        (roomy ? 4 : 0);
    // A long word gets smaller rather than broken.
    final width = MediaQuery.sizeOf(context).width;
    final room =
        (PlayFrame.sideways(context)
            ? width * 5 / 11
            : math.min(width, 620.0)) -
        36;
    final scaled = MediaQuery.textScalerOf(
      context,
    ).clamp(maxScaleFactor: ask.brief ? 1.25 : 1.5);
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: scaled,
    );
    var widest = 0.0;
    for (final word in ask.title.split(' ')) {
      if (word.length < 9) continue;
      painter
        ..text = TextSpan(
          text: word,
          style: DefaultTextStyle.of(
            context,
          ).style.merge(playText(context, size, display: true)),
        )
        ..layout();
      widest = math.max(widest, painter.width);
    }
    painter.dispose();
    if (widest > room) size *= room / widest;
    final small = playText(
      context,
      roomy ? 18 : 16,
      weight: FontWeight.w700,
      height: 1.3,
    );
    Widget text(String text, TextStyle style) => ghost
        ? _GhostText(text, style)
        : Text(text, textAlign: TextAlign.center, style: style);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MediaQuery.withClampedTextScaling(
          maxScaleFactor: ask.brief ? 1.25 : 1.5,
          child: Semantics(
            header: true,
            liveRegion: true,
            child: text(
              ask.title,
              playText(context, size, display: true, height: 1.12),
            ),
          ),
        ),
        for (final words in [?ask.note, ?ask.line])
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: text(words, small),
          ),
      ],
    );
  }
}

/// Centred text that may only hold its place.
class _GhostText extends StatelessWidget {
  const _GhostText(this.text, this.style);

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => RichText(
    textAlign: TextAlign.center,
    textScaler: MediaQuery.textScalerOf(context),
    text: TextSpan(
      text: text,
      style: DefaultTextStyle.of(context).style.merge(style),
    ),
  );
}

/// "×3" in the streak colour, landing where the question was. The one bright
/// thing outside the board, and only for a moment.
class _StreakTile extends StatelessWidget {
  const _StreakTile({
    required this.streak,
    required this.since,
    required this.clock,
    required this.leaving,
  });

  final int streak;
  final double Function() since;
  final Listenable clock;
  final Animation<double> leaving;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final words = streak >= 5 ? copy.praiseStreak5 : copy.praiseStreak3;
    TextStyle style(double size) => playText(
      context,
      size,
      display: true,
      color: PlayTone.onFace,
      height: 1.1,
    );
    final tile = OverflowBox(
      minHeight: 0,
      maxHeight: 88,
      minWidth: 0,
      maxWidth: 420,
      child: SizedBox(
        height: 74,
        child: CustomPaint(
          painter: SlabPainter(
            face: PlayTone.pop,
            depth: 9,
            radius: 22,
            outline: PlayTheme.of(context).outline,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 4, 22, 13),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: math.min(340, MediaQuery.sizeOf(context).width - 84),
              ),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: MediaQuery.withNoTextScaling(
                  child: Row(
                    children: [
                      Text(
                        '×$streak',
                        textDirection: TextDirection.ltr,
                        style: style(44),
                      ),
                      const SizedBox(width: 12),
                      Text(words, style: style(24)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return AnimatedBuilder(
      animation: Listenable.merge([clock, leaving]),
      child: Semantics(liveRegion: true, child: tile),
      builder: (context, child) {
        final t = since();
        if (t <= 0 || leaving.value >= 1) return const SizedBox();
        final squash = squashOf(t, 190, 1.2);
        final out = Curves.easeIn.transform(leaving.value);
        return Transform(
          alignment: Alignment.bottomCenter,
          transform: Matrix4.identity()
            ..translateByDouble(0, -60 * dropOf(t, 190), 0, 1)
            ..rotateZ(-.025 + rattleOf(t - 190) * .4)
            ..scaleByDouble(
              (1 + squash * .1) * (1 - out * .8),
              (1 - squash * .13) * (1 - out * .8),
              1,
              1,
            ),
          child: child,
        );
      },
    );
  }
}
