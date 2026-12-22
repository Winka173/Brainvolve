import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/design/game_thumbnail.dart';
import '../../../core/design/motion.dart';
import '../../../core/design/skill_palette.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'play_frame.dart';
import 'play_motion.dart';
import 'play_piece.dart';
import 'play_shelf.dart';
import 'play_tone.dart';

/// The page behind the intro, pause and result: a title row, content on the
/// quiet ground, and the buttons at the bottom within reach of the thumb.
class PlayPage extends StatefulWidget {
  const PlayPage({
    super.key,
    required this.title,
    required this.children,
    this.aside,
    this.buttons = const [],
    this.onBack,
    this.trailing,
    this.centred = false,
    this.keepButtons = false,
  });

  final String title;

  /// A picture above the content, or beside it on a phone on its side.
  final Widget? aside;
  final List<Widget> children;

  /// The main button first. They stay in view unless the text is too large.
  final List<Widget> buttons;

  /// Defaults to leaving the route.
  final VoidCallback? onBack;
  final Widget? trailing;

  /// Centres short content in the height that is left.
  final bool centred;

  /// Keeps the buttons in view at every text size; the text scrolls behind.
  final bool keepButtons;

  @override
  State<PlayPage> createState() => _PlayPageState();
}

class _PlayPageState extends State<PlayPage>
    with SingleTickerProviderStateMixin {
  late final _enter = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 240),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_enter.value == 0 && !_enter.isAnimating) {
      Motion.still(context) ? _enter.value = 1 : _enter.forward();
    }
  }

  @override
  void dispose() {
    _enter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tone = PlayTheme.of(context);
    final size = MediaQuery.sizeOf(context);
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final sideways = PlayFrame.sideways(context);
    // On a tablet or desktop the buttons follow the content instead.
    final roomy = size.shortestSide >= 600;
    final large = scale > 1.35;
    final pinned = widget.keepButtons
        ? !sideways && size.height >= 420 && (large || !roomy)
        : size.height >= 560 && !large && !roomy;
    // On its side the first two buttons share a row under the text.
    final row =
        sideways && (!large || widget.keepButtons) && widget.buttons.isNotEmpty;
    final buttons = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, button) in widget.buttons.skip(row ? 2 : 0).indexed)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 8),
            child: button,
          ),
      ],
    );
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!sideways) ?widget.aside,
        ...widget.children,
        if (!pinned && widget.buttons.length > (row ? 2 : 0)) ...[
          SizedBox(height: roomy ? 32 : 20),
          buttons,
        ],
      ],
    );
    Widget wide(Widget child) => Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: sideways ? 860 : 560),
        child: child,
      ),
    );
    final Widget body = sideways
        ? Row(
            children: [
              Expanded(flex: 4, child: Center(child: widget.aside)),
              Expanded(
                flex: 6,
                child: Column(
                  children: [
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            8,
                            4,
                            20,
                            8,
                          ),
                          child: content,
                        ),
                      ),
                    ),
                    if (row)
                      Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          8,
                          4,
                          20,
                          12,
                        ),
                        child: Row(
                          spacing: 10,
                          children: [
                            for (final button in widget.buttons.take(2))
                              Expanded(child: button),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          )
        : LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              child: wide(
                widget.centred || roomy
                    ? ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: math.max(0, box.maxHeight - 24),
                        ),
                        child: Center(heightFactor: 1, child: content),
                      )
                    : content,
              ),
            ),
          );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: playOverlay(tone),
      child: Scaffold(
        backgroundColor: tone.ground,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                child: wide(
                  MediaQuery.withClampedTextScaling(
                    maxScaleFactor: 1.4,
                    child: Row(
                      children: [
                        BackButton(color: tone.ink, onPressed: widget.onBack),
                        Expanded(
                          child: Text(
                            widget.title,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: playText(
                              context,
                              22,
                              display: true,
                              height: 1.1,
                            ),
                          ),
                        ),
                        SizedBox(width: 48, child: widget.trailing),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: FadeTransition(opacity: _enter, child: body),
              ),
              if (pinned && widget.buttons.isNotEmpty)
                wide(
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                    child: buttons,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Text sizes of the pages.
class PlayTitle extends StatelessWidget {
  const PlayTitle(
    this.text, {
    super.key,
    this.size = 30,
    this.announce = false,
  });

  final String text;
  final double size;
  final bool announce;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    maxScaleFactor: 1.6,
    child: Semantics(
      header: true,
      liveRegion: announce,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: playText(context, size, display: true, height: 1.14),
      ),
    ),
  );
}

class PlayText extends StatelessWidget {
  const PlayText(this.text, {super.key, this.align = TextAlign.center});

  final String text;
  final TextAlign align;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: align,
    style: playText(context, 16.5, weight: FontWeight.w600, height: 1.4),
  );
}

/// The game's picture, for a [PlayPage.aside].
class PlayArt extends StatelessWidget {
  const PlayArt({super.key});

  @override
  Widget build(BuildContext context) {
    final game = GameSkillScope.gameOf(context);
    if (game == null) return const SizedBox();
    final sideways = PlayFrame.sideways(context);
    final short = MediaQuery.sizeOf(context).height < 700;
    return Padding(
      padding: EdgeInsets.fromLTRB(0, 8, 0, sideways ? 0 : 18),
      child: Center(
        heightFactor: 1,
        child: SizedBox.square(
          dimension: short && !sideways ? 104 : 136,
          child: Hero(
            tag: 'art-${game.id}',
            createRectTween: artHeroArc,
            child: GameThumbnail(game: game, radius: 28),
          ),
        ),
      ),
    );
  }
}

/// The game's rule in one or two sentences.
class PlayRule extends StatelessWidget {
  const PlayRule(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.8,
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: playText(
              context,
              text.length > 130 ? 17 : 20,
              weight: FontWeight.w700,
              height: 1.35,
            ),
          ),
        ),
        const SizedBox(height: 22),
      ],
    );
  }
}

/// The paused screen: resume first, then the rules for whoever came to look
/// them up, then the ways out.
class PlayPause extends StatelessWidget {
  const PlayPause({
    super.key,
    required this.title,
    required this.message,
    required this.onResume,
    this.resumeLabel,
    this.onLeave,
    this.onDiscard,
    this.discardLabel,
    this.onBack,
    this.rules = const [],
    this.notice,
  });

  final String title, message;
  final VoidCallback? onResume;
  final String? resumeLabel;

  /// Leaves the game and keeps the session.
  final VoidCallback? onLeave;
  final VoidCallback? onDiscard;
  final String? discardLabel;
  final VoidCallback? onBack;
  final List<String> rules;
  final Widget? notice;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return PlayPage(
      title: title,
      onBack: onBack,
      centred: true,
      keepButtons: true,
      aside: const Padding(
        padding: EdgeInsets.only(bottom: 14),
        child: Center(heightFactor: 1, child: PlayDot(mood: DotMood.asleep)),
      ),
      buttons: [
        FilledButton(
          onPressed: onResume,
          child: Text(resumeLabel ?? copy.resume, textAlign: TextAlign.center),
        ),
        if (onLeave != null)
          OutlinedButton(
            onPressed: onLeave,
            child: Text(copy.quit, textAlign: TextAlign.center),
          ),
        if (onDiscard != null)
          TextButton(
            onPressed: onDiscard,
            child: Text(
              discardLabel ?? copy.discardSession,
              textAlign: TextAlign.center,
            ),
          ),
      ],
      children: [
        ?notice,
        PlayTitle(copy.paused, announce: true),
        const SizedBox(height: 6),
        PlayText(message),
        if (rules.isNotEmpty) ...[
          const SizedBox(height: 28),
          PlayTitle(copy.gameRules, size: 19),
          for (final rule in rules) ...[
            const SizedBox(height: 6),
            PlayText(rule),
          ],
        ],
      ],
    );
  }
}

/// The end of a session: one block per round in the head from the app icon,
/// the score, and what to do next.
class PlayResult extends StatelessWidget {
  const PlayResult({
    super.key,
    required this.title,
    required this.figure,
    required this.marks,
    required this.total,
    this.figureLabel,
    this.lines = const [],
    this.rows = const [],
    this.more = const [],
    this.buttons = const [],
    this.onBack,
    this.trailing,
  });

  final String title;

  /// The score, such as `4/6` or `100 / 100`.
  final String figure;
  final String? figureLabel;
  final List<bool> marks;
  final int total;

  /// Sentences beside the score.
  final List<String> lines;

  /// Named figures under it.
  final List<(String, String)> rows;

  /// Comparisons and other blocks at the end.
  final List<Widget> more;
  final List<Widget> buttons;
  final VoidCallback? onBack;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final scale = MediaQuery.textScalerOf(context).scale(1);
    final sideways = PlayFrame.sideways(context);
    final head = sideways
        ? math.min(size.height - 110, size.width * .3)
        : math.min(size.width - 100, size.height * (more.isEmpty ? .4 : .34));
    final under = scale > 1.25 || figure.length > 5;
    final score = Semantics(
      label: figureLabel,
      excludeSemantics: figureLabel != null,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.3,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            figure,
            maxLines: 1,
            textDirection: TextDirection.ltr,
            style: playText(
              context,
              under ? 56 : 72,
              display: true,
              height: 1.05,
            ),
          ),
        ),
      ),
    );
    final words = Column(
      crossAxisAlignment: under
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (i, line) in lines.indexed)
          Text(
            line,
            textAlign: under ? TextAlign.center : TextAlign.start,
            style: playText(
              context,
              i == 0 ? 18 : 16.5,
              weight: i == 0 ? FontWeight.w800 : FontWeight.w700,
              height: 1.3,
            ),
          ),
      ],
    );
    return PlayPage(
      title: title,
      onBack: onBack,
      trailing: trailing,
      buttons: buttons,
      centred: true,
      aside: Padding(
        padding: EdgeInsets.fromLTRB(0, 6, 0, sideways ? 0 : 18),
        child: Center(
          heightFactor: 1,
          child: ResultHead(
            marks: marks,
            total: total,
            size: head.clamp(120, 340),
          ),
        ),
      ),
      children: [
        if (under) ...[
          score,
          const SizedBox(height: 4),
          words,
        ] else
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(child: score),
              const SizedBox(width: 18),
              Flexible(child: words),
            ],
          ),
        if (rows.isNotEmpty) const SizedBox(height: 14),
        for (final (label, value) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(child: PlayText(label, align: TextAlign.start)),
                const SizedBox(width: 12),
                Text(
                  value,
                  textDirection: TextDirection.ltr,
                  style: playText(context, 18, display: true),
                ),
              ],
            ),
          ),
        ...more,
      ],
    );
  }
}

/// The profile from the app icon with a place for every round. Right rounds
/// drop in as gold blocks with a tick; a wrong round leaves its place empty
/// with a cross.
class ResultHead extends StatefulWidget {
  const ResultHead({
    super.key,
    required this.marks,
    required this.total,
    required this.size,
  });

  final List<bool> marks;
  final int total;
  final double size;

  @override
  State<ResultHead> createState() => _ResultHeadState();
}

class _ResultHeadState extends State<ResultHead>
    with SingleTickerProviderStateMixin {
  int get _ms => 900 + widget.total * 80;
  late final _run = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _ms),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_run.value == 0 && !_run.isAnimating) {
      Motion.still(context) ? _run.value = 1 : _run.forward();
    }
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    // A tap anywhere on the picture shows it finished.
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _run.value = 1,
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: _HeadPainter(
            _run,
            _ms.toDouble(),
            widget.marks,
            widget.total,
            PlayTheme.of(context),
          ),
        ),
      ),
    ),
  );
}

class _HeadPainter extends CustomPainter {
  _HeadPainter(this.run, this.ms, this.marks, this.total, this.tone)
    : super(repaint: run);

  final Animation<double> run;
  final double ms;
  final List<bool> marks;
  final int total;
  final PlayTone tone;

  static final _profile = () {
    final path = Path()..moveTo(52, 303);
    for (final p in const [
      [62, 259, 62, 259, 62, 259],
      [63, 252, 60, 247, 54, 243],
      [20, 219, 0, 181, 0, 139],
      [0, 59, 63, 0, 143, 0],
      [218, 0, 276, 51, 280, 117],
      [281, 139, 311, 161, 312, 177],
      [312, 191, 286, 191, 286, 203],
      [286, 229, 286, 229, 286, 229],
      [286, 254, 270, 269, 246, 269],
      [204, 269, 204, 269, 204, 269],
      [191, 269, 184, 276, 184, 289],
      [184, 301, 184, 301, 184, 301],
      [184, 308, 180, 312, 173, 312],
      [60, 312, 60, 312, 60, 312],
      [54, 312, 51, 308, 52, 303],
    ]) {
      path.cubicTo(
        p[0].toDouble(),
        p[1].toDouble(),
        p[2].toDouble(),
        p[3].toDouble(),
        p[4].toDouble(),
        p[5].toDouble(),
      );
    }
    return path..close();
  }();

  @override
  void paint(Canvas canvas, Size size) {
    final t = run.value >= 1 ? settled : run.value * ms;
    // Room for the thick side below and the spark at the right.
    final k = size.height / 326;
    final light = !tone.dark;
    final face = light ? const Color(0xffffffff) : const Color(0xfffff1c4);
    final side = light ? const Color(0xffbfc5cf) : PlayTone.edge(face);
    final hole = light
        ? Color.lerp(tone.well, const Color(0xffffffff), .15)!
        : Color.lerp(face, side, .5)!;
    canvas
      ..translate((size.width - 312 * k) / 2, 0)
      ..scale(k);
    final depth = 14.0;
    final paint = Paint()..color = side;
    for (var y = depth; y > 0; y -= 1.5) {
      canvas.drawPath(_profile.shift(Offset(0, y)), paint);
    }
    canvas.drawPath(_profile, Paint()..color = face);
    if (tone.outline case final color?) {
      canvas.drawPath(
        _profile,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4,
      );
    }
    if (total == 0) return;
    // A grid in the round of the skull, centred on it.
    final columns = total <= 3
        ? total
        : total <= 4
        ? 2
        : total <= 9
        ? 3
        : total <= 16
        ? 4
        : total <= 25
        ? 5
        // A long stream becomes a mosaic.
        : math.sqrt(total * 1.12).ceil();
    final rows = (total / columns).ceil();
    final pitch = math.min(math.min(216 / columns, 196 / rows), 82.0);
    final cube = pitch - math.min(9.0, pitch * .2);
    final top = 131 - rows * pitch / 2 + 4.5;
    Rect cell(int i) {
      final row = i ~/ columns;
      final n = math.min(columns, total - row * columns);
      final left = 143 - n * pitch / 2 + 4.5;
      return Rect.fromLTWH(
        left + (i % columns) * pitch,
        top + row * pitch,
        cube,
        cube,
      );
    }

    final radius = Radius.circular(cube * .24);
    for (var i = 0; i < total; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(cell(i), radius),
        Paint()..color = hole,
      );
    }
    for (var i = 0; i < math.min(total, marks.length); i++) {
      final d = t - 260 - i * 80.0;
      if (d <= 0) continue;
      final rect = cell(i);
      if (!marks[i]) {
        _mark(canvas, rect, false, PlayTone.wrong, seg(d, 0, 160) * .46);
        continue;
      }
      final drop = dropOf(d, 220), squash = squashOf(d, 220, 1.1);
      canvas
        ..save()
        ..clipPath(_profile)
        ..translate(rect.center.dx, rect.bottom - 150 * drop)
        ..scale(1 + squash * .1, 1 - squash * .13);
      final block = Rect.fromLTWH(-cube / 2, -cube, cube, cube);
      SlabPainter(
        face: PlayTone.pop,
        depth: cube * .12,
        radius: cube * .24,
        outline: tone.outline == null ? null : const Color(0xff000000),
      ).paint(canvas..translate(block.left, block.top), block.size);
      _mark(
        canvas,
        Rect.fromLTWH(0, -cube * .06, cube, cube),
        true,
        PlayTone.onFace,
        .5,
      );
      canvas.restore();
    }
    final spark = seg(
      t,
      400 + total * 80.0,
      700 + total * 80.0,
      Curves.easeOutBack,
    );
    if (spark > 0) {
      final r = 22.0 * spark;
      const c = Offset(296, 28);
      final path = Path()..moveTo(c.dx, c.dy - r);
      for (final (mx, my, ex, ey) in const [
        (.2, -.2, 1.0, 0.0),
        (.2, .2, 0.0, 1.0),
        (-.2, .2, -1.0, 0.0),
        (-.2, -.2, 0.0, -1.0),
      ]) {
        path.quadraticBezierTo(
          c.dx + mx * r,
          c.dy + my * r,
          c.dx + ex * r,
          c.dy + ey * r,
        );
      }
      canvas.drawPath(
        path,
        Paint()..color = light ? PlayTone.lit : PlayTone.pop,
      );
    }
  }

  void _mark(Canvas canvas, Rect rect, bool right, Color color, double part) {
    if (part <= 0) return;
    final s = rect.width * part;
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * .2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Offset at(double x, double y) =>
        rect.center + Offset((x - .5) * s, (y - .5) * s);
    if (right) {
      canvas.drawPath(
        Path()..addPolygon([at(.16, .54), at(.41, .77), at(.85, .25)], false),
        pen,
      );
    } else {
      canvas
        ..drawLine(at(.22, .22), at(.78, .78), pen)
        ..drawLine(at(.78, .22), at(.22, .78), pen);
    }
  }

  @override
  bool shouldRepaint(_HeadPainter old) =>
      old.marks != marks || old.total != total || old.tone != tone;
}

/// Asks before something is lost. True when the player confirms.
Future<bool> confirmPlay(
  BuildContext context, {
  required String title,
  required String body,
  required String stay,
  required String go,
}) async {
  final skill = GameSkillScope.maybeOf(context);
  final answer = await showDialog<bool>(
    context: context,
    builder: (context) {
      final dialog = PlayTheme(
        child: Builder(
          builder: (context) => AlertDialog(
            backgroundColor: PlayTheme.of(context).ground,
            title: Text(title, style: playText(context, 24, display: true)),
            content: Text(
              body,
              style: playText(context, 16.5, weight: FontWeight.w600),
            ),
            actions: [
              TextButton(
                autofocus: true,
                onPressed: () => Navigator.pop(context, false),
                child: Text(stay),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(go),
              ),
            ],
          ),
        ),
      );
      return skill == null
          ? dialog
          : GameSkillScope(skill: skill, child: dialog);
    },
  );
  return answer ?? false;
}
