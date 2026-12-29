import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';
import 'play_motion.dart';
import 'play_tone.dart';

/// A running clock for the HUD. It only shows time; the game's own clock
/// decides when time is up.
@immutable
class PlayTime {
  const PlayTime({
    required this.id,
    required this.total,
    required this.left,
    this.running = true,
  });

  /// Changes with every new countdown.
  final Object id;
  final Duration total, left;
  final bool running;

  /// The clock of one item in a stream. Seconds would change too fast to
  /// read, so it is a heavier line without a number, and the HUD keeps
  /// showing how far the stream is.
  bool get quick => total.inSeconds < 10;
}

/// The one line above a board: pause, a thin line and a short figure. With
/// [time] the line drains and the figure counts seconds; without it they show
/// the rounds. No blocks and no colour, except the clock's last seconds.
class PlayHud extends StatelessWidget {
  const PlayHud({
    super.key,
    this.onPause,
    this.progress = 0,
    this.figure,
    this.figureLabel,
    this.time,
    this.score,
    this.lives,
  });

  final VoidCallback? onPause;

  /// How much of the session is done, 0..1; ignored with [time].
  final double progress;

  /// Short text such as `2/6`, with [figureLabel] for screen readers.
  final String? figure, figureLabel;
  final PlayTime? time;
  final int? score;

  /// Lives left and lives at the start.
  final (int, int)? lives;

  static const lowMs = 5000;

  @override
  Widget build(BuildContext context) {
    final tone = PlayTheme.of(context);
    final copy = AppLocalizations.of(context);
    final style = playText(context, 21, display: true, height: 1.1);
    Widget number(String text, {String? label}) => Semantics(
      label: label,
      excludeSemantics: label != null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 132),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(text, maxLines: 1, style: style),
        ),
      ),
    );
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.4,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Row(
          children: [
            IconButton(
              tooltip: copy.pause,
              onPressed: onPause,
              iconSize: 30,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              padding: EdgeInsets.zero,
              color: tone.ink,
              disabledColor: tone.ink.withValues(alpha: .4),
              icon: const Icon(Icons.pause_rounded),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: time == null
                  ? TweenAnimationBuilder<double>(
                      tween: Tween(end: progress.clamp(0, 1)),
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 300),
                      curve: Curves.easeOut,
                      builder: (context, value, _) =>
                          _Line(value: value, color: tone.ink),
                    )
                  : _Countdown(key: ValueKey(time!.id), time: time!),
            ),
            if (lives case (final left, final all)) ...[
              const SizedBox(width: 12),
              Semantics(
                label: '$left / $all',
                child: Row(
                  children: [
                    for (var i = 0; i < all; i++)
                      Icon(
                        i < left
                            ? Icons.favorite_rounded
                            : Icons.favorite_outline_rounded,
                        size: 20,
                        color: i < left
                            ? tone.ink
                            : tone.ink.withValues(alpha: .45),
                      ),
                  ],
                ),
              ),
            ],
            if (score case final points?) ...[
              const SizedBox(width: 12),
              Row(
                children: [
                  ExcludeSemantics(
                    child: Icon(Icons.star_rounded, size: 20, color: tone.ink),
                  ),
                  const SizedBox(width: 3),
                  number('$points', label: copy.colorInAppScore(points)),
                ],
              ),
            ],
            if (figure case final text? when time?.quick ?? true) ...[
              const SizedBox(width: 12),
              number(text, label: figureLabel),
            ],
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.value, required this.color, this.height = 6});

  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size(double.infinity, height),
      painter: _LinePainter(
        value,
        color,
        PlayTheme.of(context).well,
        Directionality.of(context) == TextDirection.rtl,
      ),
    ),
  );
}

class _LinePainter extends CustomPainter {
  const _LinePainter(this.value, this.color, this.well, this.rtl);

  final double value;
  final Color color, well;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Radius.circular(size.height / 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, r),
      Paint()..color = well,
    );
    if (value <= 0) return;
    final w = math.max(size.height, size.width * value);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(rtl ? size.width - w : 0, 0, w, size.height),
        r,
      ),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.value != value ||
      old.color != color ||
      old.well != well ||
      old.rtl != rtl;
}

class _Countdown extends StatefulWidget {
  const _Countdown({super.key, required this.time});

  final PlayTime time;

  @override
  State<_Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<_Countdown>
    with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(
    vsync: this,
    duration: widget.time.total,
  );

  @override
  void initState() {
    super.initState();
    _apply();
  }

  void _apply() {
    final total = widget.time.total.inMilliseconds;
    _clock
      ..stop()
      ..value = total == 0
          ? 0
          : (widget.time.left.inMilliseconds / total).clamp(0, 1);
    if (widget.time.running) _clock.reverse();
  }

  @override
  void didUpdateWidget(_Countdown old) {
    super.didUpdateWidget(old);
    if (old.time.running != widget.time.running) _apply();
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tone = PlayTheme.of(context);
    final still = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: _clock,
      builder: (context, _) {
        final ms = _clock.value * widget.time.total.inMilliseconds;
        if (widget.time.quick) {
          // The last quarter; the line's length says the same as its colour.
          final low = _clock.value <= .28;
          return Row(
            children: [
              ExcludeSemantics(
                child: Icon(Icons.timer_rounded, size: 20, color: tone.ink),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _Line(
                  value: _clock.value,
                  color: low ? PlayTone.wrong : tone.ink,
                  height: 12,
                ),
              ),
            ],
          );
        }
        final low = ms <= PlayHud.lowMs;
        final seconds = (ms / 1000).ceil();
        final beat = low && !still && widget.time.running && ms > 0
            ? hopOf(1000 - ms % 1000, 5)
            : 0.0;
        final ink = low ? PlayTone.onVerdict : tone.ink;
        return Row(
          children: [
            Expanded(
              child: _Line(
                value: _clock.value,
                color: low ? PlayTone.wrong : tone.ink,
              ),
            ),
            const SizedBox(width: 10),
            Transform.translate(
              offset: Offset(0, -beat),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: low ? PlayTone.wrong : tone.ground,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  child: Row(
                    children: [
                      if (low) ...[
                        Icon(Icons.timer_rounded, size: 18, color: ink),
                        const SizedBox(width: 3),
                      ],
                      Text(
                        '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
                        style: playText(
                          context,
                          21,
                          display: true,
                          height: 1.1,
                          color: ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
