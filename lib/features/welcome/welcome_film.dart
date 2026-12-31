import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/design/cognivia_theme.dart';
import '../../core/design/motion.dart';
import '../../games/framework/game_definition.dart';
import '../../games/framework/play/play_shelf.dart';
import '../../games/framework/play/play_tone.dart';
import '../../l10n/generated/app_localizations.dart';
import 'film_painter.dart';
import 'film_times.dart';

/// Shows the welcome film once before [child]. Without [load] there is no
/// film; if the mark cannot be read, the app simply opens.
class WelcomeGate extends StatefulWidget {
  const WelcomeGate({super.key, this.load, this.save, required this.child});

  /// Whether the film has been seen on this device.
  final Future<bool?> Function()? load;
  final Future<void> Function()? save;
  final Widget child;

  @override
  State<WelcomeGate> createState() => _WelcomeGateState();
}

class _WelcomeGateState extends State<WelcomeGate>
    with SingleTickerProviderStateMixin {
  /// Null while the mark is being read.
  bool? _seen;

  /// Home is laid out behind the film before the film opens on it, so the
  /// change itself has nothing left to build.
  var _behind = false;
  late final AnimationController _open;
  final _film = GlobalKey<WelcomeFilmState>();
  Offset? _from;

  @override
  void initState() {
    super.initState();
    _open = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 720),
    );
    final load = widget.load;
    if (load == null) {
      _seen = true;
    } else {
      unawaited(_read(load));
    }
  }

  @override
  void dispose() {
    _open.dispose();
    super.dispose();
  }

  Future<void> _read(Future<bool?> Function() load) async {
    bool seen;
    try {
      seen = await load() ?? false;
    } on Object {
      seen = true;
    }
    if (mounted) setState(() => _seen = seen);
  }

  void _prepare() {
    if (mounted && !_behind) setState(() => _behind = true);
  }

  Future<void> _done() async {
    widget.save?.call().ignore();
    _from = _film.currentState?.hero;
    final still = Motion.still(context);
    if (!_behind) {
      _prepare();
      // Its first frames are the heavy ones; the film stands still for them.
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
    }
    if (still) {
      _open.duration = const Duration(milliseconds: 120);
    }
    setState(() {});
    await _open.forward().orCancel.catchError((Object _) {});
    if (mounted) setState(() => _seen = true);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.load == null) return widget.child;
    final seen = _seen;
    if (seen == null) {
      return ColoredBox(color: Theme.of(context).colorScheme.surface);
    }
    final opening = _open.isAnimating || _open.isCompleted;
    final still = Motion.still(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        if (seen || _behind)
          KeyedSubtree(
            key: const ValueKey('home'),
            child: TickerMode(
              enabled: seen || opening,
              child: ExcludeFocus(
                excluding: !seen,
                child: ExcludeSemantics(
                  excluding: !seen,
                  child: IgnorePointer(ignoring: !seen, child: widget.child),
                ),
              ),
            ),
          ),
        if (!seen)
          // The block opens like a lens: Home stands behind it.
          IgnorePointer(
            key: const ValueKey('film'),
            ignoring: opening,
            child: AnimatedBuilder(
              animation: _open,
              builder: (context, film) => still
                  ? Opacity(opacity: 1 - _open.value, child: film)
                  : CustomPaint(
                      foregroundPainter: _LensRing(_open, _from),
                      child: ClipPath(
                        clipper: _Lens(_open, _from),
                        child: film,
                      ),
                    ),
              child: WelcomeFilm(
                key: _film,
                onDone: () => unawaited(_done()),
                onEnd: _prepare,
              ),
            ),
          ),
      ],
    );
  }
}

/// How far the opening reaches at [t] of its time.
double _lensRadius(double t, Size size, Offset at) {
  final far = [
    Offset.zero,
    Offset(size.width, 0),
    Offset(0, size.height),
    Offset(size.width, size.height),
  ].fold(0.0, (a, corner) => math.max(a, (corner - at).distance));
  return Curves.easeInOutCubic.transform(t) * (far + 24);
}

class _Lens extends CustomClipper<Path> {
  _Lens(this.open, this.from) : super(reclip: open);

  final Animation<double> open;
  final Offset? from;

  @override
  Path getClip(Size size) {
    final all = Path()..addRect(Offset.zero & size);
    if (open.value == 0) return all;
    final at = from ?? size.center(Offset.zero);
    return all
      ..fillType = PathFillType.evenOdd
      ..addOval(
        Rect.fromCircle(center: at, radius: _lensRadius(open.value, size, at)),
      );
  }

  @override
  bool shouldReclip(_Lens old) => old.from != from;
}

/// The rim of the opening, in the colour of the block it came from.
class _LensRing extends CustomPainter {
  _LensRing(this.open, this.from) : super(repaint: open);

  final Animation<double> open;
  final Offset? from;

  @override
  void paint(Canvas canvas, Size size) {
    final t = open.value;
    if (t == 0 || t == 1) return;
    final at = from ?? size.center(Offset.zero);
    final width = 26 * math.sin(math.pi * math.sqrt(t));
    canvas.drawCircle(
      at,
      _lensRadius(t, size, at) + width / 2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = filmOrange,
    );
  }

  @override
  bool shouldRepaint(_LensRing old) => old.from != from;
}

/// Whether the film is watched at a PC, where the window may be very large.
bool get _pc => defaultTargetPlatform == TargetPlatform.windows;

/// The film itself. The player only watches: it plays through, can be
/// paused, moved on or skipped, and its last button ends it.
class WelcomeFilm extends StatefulWidget {
  const WelcomeFilm({super.key, required this.onDone, this.onEnd});

  final VoidCallback onDone;

  /// The last picture stands still: a moment to get the next page ready.
  final VoidCallback? onEnd;

  @override
  State<WelcomeFilm> createState() => WelcomeFilmState();
}

class WelcomeFilmState extends State<WelcomeFilm>
    with SingleTickerProviderStateMixin {
  /// Where the film is, 0 to 1; tests and tools set it to look at a moment.
  late final clock = AnimationController(vsync: this);
  late final AppLifecycleListener _life;
  final _images = <String, ui.Image>{};
  final _chapter = ValueNotifier(0);

  /// The chapter whose words and colours are up: they change once the new
  /// ground has reached them.
  final _shown = ValueNotifier(0);
  final _playing = ValueNotifier(false);
  final _scroll = ScrollController();

  /// Paused by the player, and held while the app is away.
  var _paused = false, _away = false, _asked = false, _done = false;
  var _still = false;

  /// The film stops after each chapter: words are being spoken, or are so
  /// large that they need scrolling.
  var _waits = false;

  double get _t => clock.value * FilmTimes.total;

  final _picture = GlobalKey();

  /// Where the block is, in the window.
  Offset? get hero {
    final box = _picture.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    final at = blockAt(_t).at * (box.size.width / filmSize.width);
    return box.localToGlobal(at);
  }

  @override
  void initState() {
    super.initState();
    clock.addListener(() {
      _chapter.value = FilmTimes.chapterAt(_t);
      _shown.value = math.max(0, FilmTimes.chapterAt(_t - 240));
    });
    // New words are read from their start.
    _shown.addListener(() {
      if (_scroll.hasClients) _scroll.jumpTo(0);
    });
    _life = AppLifecycleListener(
      onInactive: () {
        _away = true;
        _halt();
      },
      onResume: () {
        _away = false;
        if (_asked) _play();
      },
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _waits =
        MediaQuery.accessibleNavigationOf(context) ||
        MediaQuery.textScalerOf(context).scale(10) >= 15;
    final still = Motion.still(context);
    if (still != _still) {
      _still = still;
      if (still) {
        _halt();
        _show(_chapter.value);
      }
    } else if (still && !_asked) {
      _show(0);
    }
    if (!_asked) {
      _asked = true;
      unawaited(_loadArt());
    }
  }

  Future<void> _loadArt() async {
    final configuration = createLocalImageConfiguration(context);
    Future<void> load(String asset) {
      final ready = Completer<void>();
      // Cards are small: their pictures need not be read at full size.
      final ImageProvider image = asset.contains('/subjects/')
          ? ResizeImage(AssetImage(asset), width: 320)
          : AssetImage(asset);
      final stream = image.resolve(configuration);
      late final ImageStreamListener listener;
      void end() {
        stream.removeListener(listener);
        if (!ready.isCompleted) ready.complete();
      }

      listener = ImageStreamListener(
        (info, _) {
          if (mounted) {
            _images[asset] = info.image.clone();
          }
          info.dispose();
          end();
        },
        // The film goes on without a picture that cannot be read.
        onError: (_, _) => end(),
      );
      stream.addListener(listener);
      return ready.future;
    }

    await Future.wait(filmArt.map(load));
    if (!mounted) return;
    setState(() {});
    _play();
  }

  void _halt() {
    clock.stop();
    _playing.value = false;
  }

  /// Runs on from here, to the end or to where it waits.
  void _play() {
    if (!mounted || _still || _paused || _away) return;
    final to = _waits ? FilmTimes.endOf(_chapter.value) : FilmTimes.total;
    final left = to - _t;
    if (left < 1) return;
    _playing.value = true;
    clock
        .animateTo(
          to / FilmTimes.total,
          duration: Duration(milliseconds: (left / FilmTimes.pace).round()),
        )
        .whenComplete(() {
          if (!mounted) return;
          _playing.value = false;
          if (_t >= FilmTimes.total) widget.onEnd?.call();
        });
  }

  void _show(int chapter) {
    // A finished picture of the chapter.
    clock.value = FilmTimes.stills[chapter] / FilmTimes.total;
  }

  void _toggle() {
    _paused = _playing.value;
    if (_paused) return _halt();
    // Waiting at the end of a chapter, it goes on with the next.
    if (FilmTimes.endOf(_chapter.value) - _t < 1) return _forward();
    _play();
  }

  void _end() {
    if (_done) return;
    _done = true;
    _halt();
    widget.onDone();
  }

  void _forward() {
    final next = _chapter.value + 1;
    if (next >= FilmTimes.chapters) return _end();
    _paused = false;
    if (_still) return _show(next);
    // The clock runs ahead, so the picture never jumps.
    _playing.value = true;
    clock
        .animateTo(
          FilmTimes.starts[next] / FilmTimes.total,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeIn,
        )
        .whenComplete(_play);
  }

  void _back() {
    final chapter = _chapter.value;
    if (chapter == 0) return;
    _paused = false;
    if (_still) return _show(chapter - 1);
    clock.value = FilmTimes.starts[chapter - 1] / FilmTimes.total;
    _play();
  }

  @override
  void dispose() {
    _life.dispose();
    clock.dispose();
    _chapter.dispose();
    _shown.dispose();
    _playing.dispose();
    _scroll.dispose();
    for (final image in _images.values) {
      image.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final contrast = MediaQuery.highContrastOf(context);
    final tones = [
      for (final skill in const [
        SkillAxis.patterns,
        SkillAxis.memory,
        SkillAxis.patterns,
        SkillAxis.attention,
        SkillAxis.logic,
        SkillAxis.language,
        SkillAxis.problemSolving,
        SkillAxis.patterns,
      ])
        PlayTone.of(skill, theme.brightness, highContrast: contrast),
    ];
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return ValueListenableBuilder(
      valueListenable: _shown,
      builder: (context, chapter, _) {
        final brand = chapter == 0 || chapter == FilmTimes.chapters - 1;
        final ground = FilmPainter.groundOf(chapter, tones);
        final ink = brand ? Colors.white : tones[chapter].ink;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: bvSystemBars(ThemeData.estimateBrightnessForColor(ground)),
          child: PopScope(
            canPop: chapter == 0,
            onPopInvokedWithResult: (left, _) {
              if (!left) _back();
            },
            child: CallbackShortcuts(
              bindings: {
                const SingleActivator(LogicalKeyboardKey.arrowRight): rtl
                    ? _back
                    : _forward,
                const SingleActivator(LogicalKeyboardKey.arrowLeft): rtl
                    ? _forward
                    : _back,
                const SingleActivator(LogicalKeyboardKey.escape): _end,
                // Reaches here only when no button has the focus.
                const SingleActivator(LogicalKeyboardKey.enter): _forward,
                if (_pc) ...{
                  const SingleActivator(LogicalKeyboardKey.space): _forward,
                  const SingleActivator(LogicalKeyboardKey.pageDown): _forward,
                  const SingleActivator(LogicalKeyboardKey.pageUp): _back,
                },
              },
              child: Focus(
                autofocus: true,
                skipTraversal: true,
                includeSemantics: false,
                child: Material(
                  color: ground,
                  child: ClipRect(
                    child: SafeArea(
                      child: LayoutBuilder(
                        builder: (context, box) => Stack(
                          children: [
                            _page(context, box.biggest, chapter, tones, ink),
                            Positioned(
                              left: 0,
                              right: 0,
                              top: 0,
                              child: _bar(context, ink),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _page(
    BuildContext context,
    Size size,
    int chapter,
    List<PlayTone> tones,
    Color ink,
  ) {
    final beside =
        size.width > size.height && (size.width >= 720 || size.height < 480);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final stage = _Stage(
      words: !beside
          ? 0
          : rtl
          ? -1
          : 1,
      picture: _picture,
      clock: clock,
      images: _images,
      tones: tones,
    );
    // At a PC the words and the button grow with the window, as the picture
    // does.
    final grow = _pc
        ? math.min(size.width / 1280, size.height / 660).clamp(1.0, 1.6)
        : 1.0;
    final button = _button(context, chapter, tones[chapter], grow);
    if (beside) {
      return Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(24, 60, 32, 20),
        child: Row(
          children: [
            Expanded(flex: 6, child: stage),
            const SizedBox(width: 48),
            Expanded(
              flex: 5,
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: 440 * grow),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Flexible(
                        child: SingleChildScrollView(
                          controller: _scroll,
                          child: _Captions(
                            chapter: chapter,
                            ink: ink,
                            start: true,
                            sizes: size.width >= 1000
                                ? (46 * grow, 21 * grow)
                                : size.height < 480
                                ? (27, 16)
                                : (36, 19),
                          ),
                        ),
                      ),
                      SizedBox(height: 20 * grow),
                      button,
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 56, bottom: 16),
      child: Column(
        children: [
          Expanded(child: stage),
          const SizedBox(height: 12),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 560,
              maxHeight: size.height * .46,
            ),
            child: SingleChildScrollView(
              controller: _scroll,
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: _Captions(
                chapter: chapter,
                ink: ink,
                sizes: size.width >= 700 ? (40, 20) : (29, 17),
              ),
            ),
          ),
          const SizedBox(height: 16),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(width: double.infinity, child: button),
            ),
          ),
        ],
      ),
    );
  }

  Widget _button(
    BuildContext context,
    int chapter,
    PlayTone tone,
    double grow,
  ) {
    final copy = AppLocalizations.of(context);
    final last = chapter == FilmTimes.chapters - 1;
    final brand = last || chapter == 0;
    return FilledButton(
      key: const ValueKey('welcome-next'),
      style:
          bvFilledButton(
            Theme.of(context).colorScheme,
            Theme.of(context).textTheme,
          ).copyWith(
            // Face and label change together, or one hides the other.
            animationDuration: Duration.zero,
            minimumSize: WidgetStatePropertyAll(Size(64, 56 * grow)),
            backgroundColor: WidgetStatePropertyAll(
              brand ? Colors.white : tone.action,
            ),
            foregroundColor: WidgetStatePropertyAll(
              brand ? const Color(0xff312a9c) : tone.onAction,
            ),
            side: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.focused)
                  ? BorderSide(
                      color: brand ? PlayTone.pop : tone.focus,
                      width: 3,
                      strokeAlign: BorderSide.strokeAlignOutside,
                    )
                  : null,
            ),
          ),
      onPressed: _forward,
      child: Text(
        last ? copy.welcomeStart : copy.welcomeNext,
        textScaler: grow == 1
            ? null
            : TextScaler.linear(
                MediaQuery.textScalerOf(context).scale(16) / 16 * grow,
              ),
      ),
    );
  }

  /// The line above a game: pause, how far, and here a way out.
  Widget _bar(BuildContext context, Color ink) {
    final copy = AppLocalizations.of(context);
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.4,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: SizedBox(
          height: 56,
          child: Row(
            children: [
              ValueListenableBuilder(
                valueListenable: _playing,
                builder: (context, playing, _) => IconButton(
                  tooltip: playing ? copy.pause : copy.resume,
                  // With reduced motion there is nothing to pause.
                  onPressed: _still || !playing && _t >= FilmTimes.total
                      ? null
                      : _toggle,
                  iconSize: 30,
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  color: ink,
                  disabledColor: ink.withValues(alpha: .4),
                  icon: Icon(
                    playing || _still
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: ExcludeSemantics(
                  child: CustomPaint(
                    size: const Size(double.infinity, 6),
                    painter: _LinePainter(
                      clock,
                      ink,
                      Directionality.of(context) == TextDirection.rtl,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              TextButton(
                key: const ValueKey('welcome-skip'),
                onPressed: _end,
                style: TextButton.styleFrom(
                  foregroundColor: ink,
                  minimumSize: const Size(48, 48),
                  textStyle: bvButtonLabel(
                    Theme.of(context).textTheme,
                    size: 17,
                  ),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 120),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(copy.dailySkip, maxLines: 1),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One part per chapter, filling as it plays.
class _LinePainter extends CustomPainter {
  _LinePainter(this.clock, this.ink, this.rtl) : super(repaint: clock);

  final Animation<double> clock;
  final Color ink;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    const gap = 5.0;
    final n = FilmTimes.chapters;
    final part = (size.width - gap * (n - 1)) / n;
    final t = clock.value * FilmTimes.total;
    if (rtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    for (var i = 0; i < n; i++) {
      final start = FilmTimes.starts[i], end = FilmTimes.endOf(i);
      final done = ((t - start) / (end - start)).clamp(0.0, 1.0);
      final rect = Rect.fromLTWH(i * (part + gap), 0, part, size.height);
      const round = Radius.circular(3);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, round),
        Paint()..color = ink.withValues(alpha: .24),
      );
      if (done > 0) {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              rect.left,
              0,
              math.max(size.height, part * done),
              size.height,
            ),
            round,
          ),
          Paint()..color = ink,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.ink != ink || old.rtl != rtl;
}

/// The picture, scaled to the room there is. It has no edge: the ground and
/// what hangs in the air go on behind the caption.
class _Stage extends StatelessWidget {
  const _Stage({
    required this.picture,
    required this.words,
    required this.clock,
    required this.images,
    required this.tones,
  });

  /// Finds the picture in the window.
  final GlobalKey picture;

  /// See [FilmPainter.words].
  final int words;
  final Animation<double> clock;
  final Map<String, ui.Image> images;
  final List<PlayTone> tones;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ExcludeSemantics(
      child: IgnorePointer(
        child: LayoutBuilder(
          builder: (context, box) {
            final scale = math.min(
              math.min(
                box.maxWidth / filmSize.width,
                box.maxHeight / filmSize.height,
              ),
              2.0,
            );
            final size = filmSize * math.max(scale, .1);
            return Center(
              child: SizedBox.fromSize(
                key: picture,
                size: size,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: FilmPainter(
                            clock: clock,
                            // A new map says that the pictures have come.
                            images: {...images},
                            tones: tones,
                            words: words,
                            figure: playText(
                              context,
                              30,
                              display: true,
                              height: 1,
                            ),
                            streak: [
                              for (var d = 1; d <= 7; d++) copy.streakLabel(d),
                            ],
                            rtl:
                                Directionality.of(context) == TextDirection.rtl,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      bottom: 0,
                      child: Transform.scale(
                        scale: scale,
                        alignment: Alignment.bottomLeft,
                        child: SizedBox(
                          width: filmSize.width,
                          child: _Shelf(clock),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// The real shelf of the games under the three boards.
class _Shelf extends StatelessWidget {
  const _Shelf(this.clock);

  final Animation<double> clock;

  static const _from = [Offset(92, 248), Offset(108, 232), Offset(209, 111)];

  @override
  Widget build(BuildContext context) => PlayTheme(
    skill: SkillAxis.memory,
    child: AnimatedBuilder(
      animation: clock,
      builder: (context, _) {
        final t = clock.value * FilmTimes.total;
        if (t < 4250 || t >= FilmTimes.shelfOut) {
          return const SizedBox();
        }
        final rounds = FilmTimes.verdicts.where((v) => t >= v).length;
        final board = FilmTimes.boardIn.lastIndexWhere((b) => t >= b);
        final since = rounds == 0 ? 0.0 : t - FilmTimes.verdicts[rounds - 1];
        // With the first board.
        final up = Curves.easeOutBack.transform(
          ((t - 4250) / 400).clamp(0.0, 1.0),
        );
        return Transform.scale(
          scale: up,
          child: PlayShelf(
            marks: [for (var i = 0; i < rounds; i++) true],
            total: 3,
            verdict: rounds > 0 && rounds > board ? true : null,
            sinceVerdict: () => since,
            sinceEnter: () => board < 0 ? 0 : t - FilmTimes.boardIn[board],
            clock: clock,
            from: () => rounds == 0
                ? null
                : _from[rounds - 1] -
                      Offset(0, filmSize.height - PlayShelf.height),
          ),
        );
      },
    ),
  );
}

/// The words of the chapter. They keep the height of the longest chapter, so
/// the picture never moves.
class _Captions extends StatelessWidget {
  const _Captions({
    required this.chapter,
    required this.ink,
    required this.sizes,
    this.start = false,
  });

  final int chapter;
  final Color ink;

  /// Of the title and the text.
  final (double, double) sizes;

  /// Beside the picture they start at one edge; under it they are centred.
  final bool start;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final words = [
      (copy.welcomeMeetTitle, copy.welcomeMeetText),
      (copy.welcomePlayTitle, copy.welcomePlayText),
      (copy.welcomeChooseTitle, copy.welcomeChooseText),
      (copy.dailyTitle, copy.welcomeDayText),
      (copy.welcomeClimbTitle, copy.welcomeClimbText),
      (copy.welcomeModesTitle, copy.welcomeModesText),
      (copy.gardenTitle, copy.welcomeGardenText),
      (copy.welcomeGrowTitle, copy.welcomeGrowText),
    ];
    final align = start ? TextAlign.start : TextAlign.center;
    Widget caption(int i) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          child: _WholeWords(
            words[i].$1,
            align: align,
            style: playText(
              context,
              sizes.$1,
              display: true,
              color: ink,
              height: 1.15,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          words[i].$2,
          textAlign: align,
          style: playText(
            context,
            sizes.$2,
            color: ink,
            weight: FontWeight.w600,
            height: 1.4,
          ),
        ),
      ],
    );
    final still = Motion.still(context);
    return Stack(
      alignment: start
          ? AlignmentDirectional.centerStart
          : AlignmentDirectional.topCenter,
      children: [
        for (var i = 0; i < words.length; i++)
          ExcludeSemantics(
            child: Visibility(
              visible: false,
              maintainSize: true,
              maintainAnimation: true,
              maintainState: true,
              child: caption(i),
            ),
          ),
        Semantics(
          liveRegion: true,
          child: AnimatedSwitcher(
            duration: Duration(milliseconds: still ? 120 : 520),
            switchInCurve: const Interval(.42, 1, curve: Curves.easeOutCubic),
            switchOutCurve: const Interval(.66, 1, curve: Curves.easeIn),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: still
                  ? child
                  : AnimatedBuilder(
                      animation: animation,
                      builder: (context, child) => Transform.translate(
                        offset: Offset(0, 18 * (1 - animation.value)),
                        child: child,
                      ),
                      child: child,
                    ),
            ),
            child: KeyedSubtree(
              key: ValueKey(chapter),
              child: caption(chapter),
            ),
          ),
        ),
      ],
    );
  }
}

/// A headline whose longest word always fits its line: it grows less than the
/// text under it, and gets smaller before a word would break.
class _WholeWords extends StatelessWidget {
  const _WholeWords(this.text, {required this.align, required this.style});

  final String text;
  final TextAlign align;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.5,
    child: LayoutBuilder(
      builder: (context, box) {
        final painter = TextPainter(
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        );
        var widest = 1.0;
        for (final word in text.split(' ')) {
          // Languages without spaces break anywhere.
          if (word.runes.any((r) => r > 0x0e00 && r < 0xe000)) continue;
          painter
            ..text = TextSpan(text: word, style: style)
            ..layout();
          widest = math.max(widest, painter.width + 1);
        }
        final fit = math.min(1.0, box.maxWidth / widest);
        final fitted = style.copyWith(fontSize: style.fontSize! * fit);
        final headline = Text(text, textAlign: align, style: fitted);
        if (!_pc) {
          painter.dispose();
          return headline;
        }
        // At a PC the lines of a headline are about as long as each other:
        // no last word is left alone.
        painter.text = TextSpan(
          text: text,
          style: DefaultTextStyle.of(context).style.merge(fitted),
        );
        int lines(double width) {
          painter.layout(maxWidth: width);
          return painter.computeLineMetrics().length;
        }

        final most = lines(box.maxWidth);
        var narrow = box.maxWidth / 2, wide = box.maxWidth;
        while (most > 1 && wide - narrow > 4) {
          final middle = (narrow + wide) / 2;
          lines(middle) > most ? narrow = middle : wide = middle;
        }
        painter.dispose();
        return Align(
          alignment: align == TextAlign.start
              ? AlignmentDirectional.centerStart
              : Alignment.center,
          heightFactor: 1,
          child: SizedBox(
            width: math.min(wide + 1, box.maxWidth),
            child: headline,
          ),
        );
      },
    ),
  );
}
