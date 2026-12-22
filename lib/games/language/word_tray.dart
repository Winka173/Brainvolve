import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/design/motion.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/play/play.dart';

/// Letter pieces that fly from their places into a row of slots and back.
/// The screen owns the word being built; this widget only shows it, plays
/// the verdict and carries the letters.
class WordTray extends StatefulWidget {
  const WordTray({
    super.key,
    required this.tiles,
    required this.picked,
    required this.accepted,
    required this.misses,
    required this.rtl,
    required this.onToggle,
    this.wrong = false,
    this.onSettled,
  });

  final List<String> tiles;

  /// Letters of the word so far, in order.
  final List<int> picked;

  /// How many words this board has accepted; a new one turns the letters
  /// green before they go home.
  final int accepted;

  /// How many guesses were turned down; a new one shakes the letters.
  final int misses;

  /// Whether words of this language run from right to left.
  final bool rtl;
  final ValueChanged<int>? onToggle;

  /// The word in the slots was turned down.
  final bool wrong;

  /// Called once an accepted word has had its moment.
  final VoidCallback? onSettled;

  @override
  State<WordTray> createState() => _WordTrayState();
}

class _WordTrayState extends State<WordTray> with TickerProviderStateMixin {
  /// Letters of the word just accepted, still in the slots.
  var _solved = const <int>[];
  late List<int> _before = List.of(widget.picked);
  late final _cheer = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 720),
  );
  late final _shake = AnimationController(
    vsync: this,
    value: 1,
    duration: const Duration(milliseconds: 460),
  );

  @override
  void initState() {
    super.initState();
    _cheer.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() => _solved = const []);
        widget.onSettled?.call();
      }
    });
  }

  @override
  void didUpdateWidget(WordTray old) {
    super.didUpdateWidget(old);
    if (old.tiles != widget.tiles) {
      _solved = const [];
      _cheer.stop();
    } else if (widget.accepted > old.accepted && widget.picked.isEmpty) {
      _solved = _before;
      _cheer.forward(from: 0);
    } else if (widget.picked.isNotEmpty) {
      _solved = const [];
    }
    if (widget.misses > old.misses && !Motion.still(context)) {
      _shake.forward(from: 0);
    }
    _before = List.of(widget.picked);
  }

  @override
  void dispose() {
    _cheer.dispose();
    _shake.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, box) => _lay(context, box.biggest));

  Widget _lay(BuildContext context, Size size) {
    final copy = AppLocalizations.of(context);
    final n = widget.tiles.length;
    const pad = 8.0, gap = 14.0;
    final wide = math.min(size.width, 640.0);
    final slotW = math.min(76.0, (wide - pad * 2) / n);
    final slotH = math.min(slotW * 1.25, size.height * .22);
    final trayH = slotH + pad * 2;
    // Rows of three or four keep letters large and the thumb close.
    final rack = packPieces(
      n,
      Size(wide, math.max(0, size.height - trayH - gap)),
      columns: n <= 6 ? 3 : 4,
      gap: 10,
      maxWidth: 128,
      maxAspect: 1.25,
      rtl: widget.rtl,
    );
    final rackH =
        rack.map((r) => r.bottom).reduce(math.max) -
        rack.map((r) => r.top).reduce(math.min);
    final top = math.max(0.0, (size.height - trayH - gap - rackH) / 2);
    final left = (size.width - wide) / 2;
    final shift = Offset(
      left,
      top + trayH + gap - rack.map((r) => r.top).reduce(math.min),
    );
    Rect home(int i) => rack[i].shift(shift);
    final slotsLeft = (size.width - slotW * n) / 2;
    Rect slot(int at) => Rect.fromLTWH(
      slotsLeft + (widget.rtl ? n - 1 - at : at) * slotW + 2.5,
      top + pad,
      slotW - 5,
      slotH,
    );
    final word = _solved.isNotEmpty ? _solved : widget.picked;
    final tone = PlayTheme.of(context);
    final radius = (home(0).shortestSide * .19).clamp(10.0, 30.0);

    Widget letter(int i) {
      final at = word.indexOf(i);
      final placed = at >= 0;
      final text = widget.tiles[i];
      final piece = PlayPiece(
        order: i,
        look: _solved.contains(i) ? PieceLook.right : PieceLook.idle,
        wave: placed ? at * 45.0 : 0,
        face: PlayTone.letter(i),
        tapKey: ValueKey('word-tile-$i'),
        label: placed && _solved.isEmpty
            ? copy.wordRemoveTile(i + 1, text)
            : copy.wordTile(i + 1, text),
        onTap: widget.onToggle == null ? null : () => widget.onToggle!(i),
        content: (look, ink) => Padding(
          padding: const EdgeInsets.all(5),
          child: MediaQuery.withNoTextScaling(
            child: FittedBox(
              child: Text(
                text,
                style: playText(
                  context,
                  56,
                  display: true,
                  color: ink,
                  // Scripts with marks below the line need more room.
                  height: widget.rtl ? 1.75 : 1.2,
                ),
              ),
            ),
          ),
        ),
      );
      return PlayMover(
        key: ValueKey(i),
        place: placed ? at : -1,
        rect: placed ? slot(at) : home(i),
        child: AnimatedBuilder(
          animation: _shake,
          child: piece,
          builder: (context, child) => !placed || _shake.value >= 1
              ? child!
              : Transform.rotate(
                  angle: rattleOf(_shake.value * 460 - at * 25) * 1.4,
                  child: child,
                ),
        ),
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: slotsLeft - pad,
          top: top,
          width: slotW * n + pad * 2,
          height: trayH,
          child: Semantics(
            container: true,
            label: word.isEmpty
                ? copy.wordBuildHere
                : [for (final i in word) widget.tiles[i]].join(),
            child: PlayWell(radius: 22),
          ),
        ),
        for (var at = 0; at < n; at++)
          Positioned(
            left: slot(at).center.dx - 8,
            top: slot(at).bottom - 7,
            width: 16,
            height: 5,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: tone.outline ?? tone.ground,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
        for (var i = 0; i < n; i++)
          Positioned.fromRect(
            rect: home(i),
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: PlayWell(radius: radius),
            ),
          ),
        // Letters of the word are painted last, above the ones at home.
        for (var i = 0; i < n; i++)
          if (!word.contains(i)) letter(i),
        for (final i in word) letter(i),
        if (_solved.isNotEmpty || (widget.wrong && word.isNotEmpty))
          Positioned(
            left: widget.rtl
                ? slotsLeft - pad - 8
                : slotsLeft + slotW * n + pad + 8 - 32,
            top: top - 12,
            child: ExcludeSemantics(
              child: TweenAnimationBuilder<double>(
                key: ValueKey((_solved.isNotEmpty, widget.misses)),
                tween: Tween(begin: Motion.still(context) ? 1 : 0, end: 1),
                duration: const Duration(milliseconds: 240),
                builder: (context, t, _) => Transform.scale(
                  scale: Curves.easeOutBack.transform(t),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: _solved.isNotEmpty
                          ? PlayTone.right
                          : PlayTone.wrong,
                      borderRadius: BorderRadius.circular(
                        _solved.isNotEmpty ? 16 : 9,
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: VerdictMark(
                        _solved.isNotEmpty,
                        t,
                        PlayTone.onVerdict,
                        20,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Words as small flat blocks, for lists after a board.
class WordBlocks extends StatelessWidget {
  const WordBlocks({super.key, required this.words, this.found = false});

  final List<String> words;

  /// Found words stand out; others are quiet.
  final bool found;

  @override
  Widget build(BuildContext context) {
    final tone = PlayTheme.of(context);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final word in words)
          DecoratedBox(
            decoration: BoxDecoration(
              color: found ? tone.token : tone.well,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Text(
                word,
                style: playText(
                  context,
                  found ? 26 : 19,
                  display: true,
                  color: found ? PlayTone.onFace : null,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
