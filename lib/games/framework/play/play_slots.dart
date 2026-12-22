import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/audio/haptics.dart';
import '../../../core/design/skill_palette.dart';
import '../game_definition.dart';
import 'play_grid.dart';
import 'play_piece.dart';
import 'play_text.dart';
import 'play_tone.dart';

/// A piece that is put into a place.
@immutable
class SlotPiece {
  const SlotPiece({
    this.text,
    this.child,
    required this.label,
    this.placedLabel,
    this.face,
    this.tapKey,
    this.direction,
  }) : assert(text != null || child != null);

  final String? text;

  /// Any other drawing, in the piece's ink.
  final Widget Function(Color ink)? child;

  /// For screen readers, at home and in a place.
  final String label;
  final String? placedLabel;
  final Color? face;
  final Key? tapKey;
  final TextDirection? direction;
}

/// Lays words out in reading lines, each as wide as it needs, in the largest
/// size up to [size] at which all of them fit into [space].
({List<Rect> rects, double font, double height}) flowPieces(
  BuildContext context,
  List<String> texts,
  Size space, {
  double size = 26,
  double least = 13,
  double gap = 8,
  double pad = 16,
  double height = 54,
  bool rtl = false,
}) {
  final painter = TextPainter(textDirection: TextDirection.ltr);
  final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.4);
  final base = DefaultTextStyle.of(context).style;
  var font = size * scale;
  late List<List<(int, double)>> lines;
  while (true) {
    lines = [[]];
    var x = 0.0;
    var fits = true;
    for (final (i, text) in texts.indexed) {
      painter
        ..text = TextSpan(
          text: text,
          style: base.merge(playText(context, font, display: true)),
        )
        ..layout();
      final w = math.max(48.0, painter.width + pad * 2 + 2);
      fits = fits && w <= space.width;
      final width = math.min(w, space.width);
      if (x > 0 && x + width > space.width) {
        lines.add([]);
        x = 0;
      }
      lines.last.add((i, width));
      x += width + gap;
    }
    final tall = lines.length * (height + gap) - gap;
    if (font <= least || fits && tall <= space.height) break;
    font -= 1;
  }
  painter.dispose();
  final rects = List.filled(texts.length, Rect.zero);
  for (final (row, line) in lines.indexed) {
    final wide = line.fold(-gap, (sum, item) => sum + item.$2 + gap);
    var x = (space.width - wide) / 2;
    for (final (i, w) in line) {
      final left = rtl ? space.width - x - w : x;
      rects[i] = Rect.fromLTWH(left, row * (height + gap), w, height);
      x += w + gap;
    }
  }
  return (
    rects: rects,
    font: font,
    height: texts.isEmpty ? 0 : lines.length * (height + gap) - gap,
  );
}

/// Words as pieces in reading lines, such as a sentence to tap in.
class PlayFlow extends StatelessWidget {
  const PlayFlow({
    super.key,
    required this.texts,
    required this.builder,
    this.size = 28,
    this.height = 54,
    this.gap = 8,
    this.rtl = false,
  });

  final List<String> texts;

  /// Builds a piece whose text takes [font] at the most.
  final Widget Function(BuildContext context, int index, double font) builder;
  final double size, height, gap;
  final bool rtl;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final wide = math.min(box.maxWidth, 620.0);
      final flow = flowPieces(
        context,
        texts,
        Size(wide, box.maxHeight),
        size: size,
        height: height,
        gap: gap,
        rtl: rtl,
      );
      final shift = Offset(
        (box.maxWidth - wide) / 2,
        math.max(0, (box.maxHeight - flow.height) / 2),
      );
      return Stack(
        clipBehavior: Clip.none,
        children: [
          for (final (i, rect) in flow.rects.indexed)
            Positioned.fromRect(
              rect: rect.shift(shift),
              child: FocusTraversalOrder(
                order: NumericFocusOrder(i.toDouble()),
                child: builder(context, i, flow.font),
              ),
            ),
        ],
      );
    },
  );
}

/// Pieces that go from their homes into places, by a tap or by dragging: into
/// fixed slots in one or more rows, or with [PlaySlots.line] one after the
/// other into a line of words.
class PlaySlots extends StatelessWidget {
  const PlaySlots({
    super.key,
    required this.pieces,
    required this.at,
    required List<int> this.rows,
    required this.onPiece,
    this.onSlot,
    this.onDrop,
    this.slotLabel,
    this.slotHint,
    this.active,
    this.held,
    this.look,
    this.joins = const {},
    this.face,
    this.rtl = false,
    this.columns,
    this.share = .34,
    this.slotSize = const Size(84, 96),
    this.size = 44,
    this.boardLabel,
  });

  /// [at] holds the pieces of the line in their order.
  const PlaySlots.line({
    super.key,
    required this.pieces,
    required this.at,
    required this.onPiece,
    this.look,
    this.face,
    this.rtl = false,
    this.share = .46,
    this.size = 26,
    this.boardLabel,
  }) : rows = null,
       onSlot = null,
       onDrop = null,
       slotLabel = null,
       slotHint = null,
       active = null,
       held = null,
       joins = const {},
       columns = null,
       slotSize = Size.zero;

  final List<SlotPiece> pieces;

  /// The piece in each place, or null.
  final List<int?> at;

  /// How many places each row has.
  final List<int>? rows;

  /// A tap on a piece, wherever it is.
  final ValueChanged<int>? onPiece;

  /// A tap on a place, taken or not; then a placed piece belongs to its place.
  final ValueChanged<int>? onSlot;

  /// A piece dropped on a place, or on null for home. Without it a dropped
  /// piece does what a tap does.
  final void Function(int piece, int? place)? onDrop;
  final String Function(int place)? slotLabel;

  /// A faint sign on an empty place.
  final String Function(int place)? slotHint;

  /// The place that takes the next piece, where the player chooses it.
  final int? active;

  /// The piece that goes to the place tapped next.
  final int? held;

  /// The verdict on a place.
  final PieceLook Function(int place)? look;

  /// A sign under a row, such as "=".
  final Map<int, String> joins;
  final Color? face;
  final bool rtl;

  /// Pieces beside each other at home; as fits when null.
  final int? columns;

  /// The most the places take of the height.
  final double share;
  final Size slotSize;

  /// The largest text.
  final double size;

  /// Read for the places as a whole; announced when it changes.
  final String? boardLabel;

  @override
  Widget build(BuildContext context) =>
      LayoutBuilder(builder: (context, box) => _lay(context, box.biggest));

  Widget _lay(BuildContext context, Size space) {
    final tone = PlayTheme.of(context);
    final wide = math.min(space.width, 640.0);
    final left = (space.width - wide) / 2;
    const between = 18.0;
    final n = pieces.length;
    final slots = <Rect>[];
    final homes = <Rect>[];
    final signs = <(String, Rect)>[];
    Rect? tray;
    var font = size;

    if (rows case final rows?) {
      const gap = 7.0, joinH = 36.0;
      final most = rows.reduce(math.max);
      final w = math.min(slotSize.width, (wide - gap * (most - 1)) / most);
      final h = math.min(
        math.min(slotSize.height, w * slotSize.height / slotSize.width),
        (space.height * share -
                gap * (rows.length - 1) -
                joins.length * joinH) /
            rows.length,
      );
      var y = 0.0;
      for (final (r, count) in rows.indexed) {
        final x = (space.width - w * count - gap * (count - 1)) / 2;
        for (var c = 0; c < count; c++) {
          slots.add(
            Rect.fromLTWH(
              x + (rtl ? count - 1 - c : c) * (w + gap),
              y,
              w,
              math.max(h, 34),
            ),
          );
        }
        y += math.max(h, 34) + gap;
        if (joins[r] case final sign?) {
          signs.add((sign, Rect.fromLTWH(0, y - gap, space.width, joinH)));
          y += joinH - gap;
        }
      }
      final top = y - gap;
      homes.addAll([
        for (final r in packPieces(
          n,
          Size(wide, math.max(0, space.height - top - between)),
          columns: columns,
          gap: 10,
          maxWidth: 128,
          maxAspect: 1.3,
          rtl: rtl,
        ))
          r.shift(Offset(left, 0)),
      ]);
      final rackTop = homes.map((r) => r.top).reduce(math.min);
      final rackH = homes.map((r) => r.bottom).reduce(math.max) - rackTop;
      final start = math.max(0.0, (space.height - top - between - rackH) / 2);
      for (var i = 0; i < slots.length; i++) {
        slots[i] = slots[i].shift(Offset(0, start));
      }
      for (var i = 0; i < signs.length; i++) {
        signs[i] = (signs[i].$1, signs[i].$2.shift(Offset(0, start)));
      }
      for (var i = 0; i < n; i++) {
        homes[i] = homes[i].shift(Offset(0, start + top + between - rackTop));
      }
    } else {
      // The line keeps the room of all the pieces, so nothing below it moves.
      const pad = 10.0;
      final texts = [for (final piece in pieces) piece.text!];
      Size part(double share) =>
          Size(wide - pad * 2, space.height * share - pad * 2 - between / 2);
      final all = flowPieces(context, texts, part(share), size: size, rtl: rtl);
      final rack = flowPieces(
        context,
        texts,
        part(1 - share),
        size: all.font,
        rtl: rtl,
      );
      font = rack.font;
      final placed = [for (final i in at) ?i];
      final line = flowPieces(
        context,
        [for (final i in placed) texts[i]],
        part(share),
        size: math.min(size, font),
        rtl: rtl,
      );
      final height = all.height + pad * 2;
      final start = math.max(
        0.0,
        (space.height - height - between - rack.height) / 2,
      );
      tray = Rect.fromLTWH(left, start, wide, height);
      slots.addAll([
        for (final r in line.rects) r.shift(Offset(left + pad, start + pad)),
      ]);
      homes.addAll([
        for (final r in rack.rects)
          r.shift(Offset(left + pad, start + height + between)),
      ]);
    }

    final radius = (homes.first.shortestSide * .19).clamp(10.0, 24.0);
    final placeOf = {for (final (place, piece) in at.indexed) ?piece: place};
    final live = onPiece != null || onSlot != null;

    void drop(int piece, int? place) {
      if (onDrop != null) {
        onDrop!(piece, place);
      } else if (placeOf.containsKey(piece) != (place != null)) {
        onPiece?.call(piece);
      }
    }

    Widget target(int? place, Widget Function(bool over) builder) =>
        DragTarget<int>(
          onWillAcceptWithDetails: (d) {
            final ok = live && placeOf[d.data] != place;
            if (ok) Haptics.selection();
            return ok;
          },
          onAcceptWithDetails: (d) => drop(d.data, place),
          builder: (context, over, _) => builder(over.isNotEmpty),
        );

    Widget piece(int i) {
      final item = pieces[i];
      final place = placeOf[i];
      final placed = place != null;
      final look = placed && this.look != null
          ? this.look!(place)
          : this.look != null
          ? PieceLook.rest
          : i == held
          ? PieceLook.lit
          : PieceLook.idle;
      final tap = placed && onSlot != null
          ? () => onSlot!(place)
          : onPiece == null
          ? null
          : () => onPiece!(i);
      Widget slab({bool lifted = false}) => PlayPiece(
        order: lifted ? 0 : i,
        quick: lifted,
        wave: placed ? place * 45.0 : 0,
        look: look,
        face: item.face ?? face ?? tone.faces.first,
        label: placed ? item.placedLabel ?? item.label : item.label,
        tapKey: lifted ? null : item.tapKey,
        onTap: lifted ? null : tap,
        content: (look, ink) =>
            item.child?.call(ink) ??
            PieceText(
              item.text!,
              color: ink,
              // Room for the mark in the corner.
              size: rows == null
                  ? font
                  : look == PieceLook.right || look == PieceLook.wrong
                  ? size * .78
                  : size,
              pad: rows == null
                  ? const EdgeInsets.symmetric(horizontal: 6, vertical: 3)
                  : const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              direction: item.direction,
            ),
      );
      final rect = placed ? slots[place] : homes[i];
      final skill = GameSkillScope.maybeOf(context);
      final body = LongPressDraggable<int>(
        data: i,
        delay: const Duration(milliseconds: 140),
        maxSimultaneousDrags: live && tap != null ? 1 : 0,
        feedback: SizedBox.fromSize(
          size: rect.size,
          child: PlayTheme(
            skill: skill ?? SkillAxis.logic,
            child: Transform.scale(scale: 1.08, child: slab(lifted: true)),
          ),
        ),
        childWhenDragging: Opacity(opacity: .3, child: slab()),
        child: slab(),
      );
      final own = target(place, (over) => _ringed(body, over, tone));
      return PlayMover(
        key: ValueKey(i),
        place: placed ? place : -1,
        rect: rect,
        child: FocusTraversalOrder(
          order: NumericFocusOrder(placed ? place.toDouble() : 100.0 + i),
          child: own,
        ),
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Dropped anywhere else, a piece goes home.
        Positioned.fill(child: target(null, (_) => const SizedBox.expand())),
        if (boardLabel case final label?)
          Positioned.fromRect(
            rect: tray ?? slots.reduce((a, b) => a.expandToInclude(b)),
            child: IgnorePointer(
              child: Semantics(
                container: true,
                liveRegion: true,
                label: label,
                child: const SizedBox.expand(),
              ),
            ),
          ),
        if (tray != null)
          Positioned.fromRect(
            rect: tray,
            child: target(
              at.length,
              (over) => _ringed(const PlayWell(radius: 22), over, tone),
            ),
          )
        else
          for (final (place, rect) in slots.indexed)
            Positioned.fromRect(
              rect: rect,
              child: target(place, (over) {
                final empty = at[place] == null;
                final well = _ringed(
                  PlayWell(
                    radius: radius,
                    child: empty && slotHint != null
                        ? PieceText(
                            slotHint!(place),
                            color: tone.ink.withValues(alpha: .62),
                            size: 24,
                          )
                        : null,
                  ),
                  over || active == place,
                  tone,
                );
                if (!empty || onSlot == null) {
                  return empty && slotLabel != null
                      ? Semantics(
                          label: slotLabel!(place),
                          excludeSemantics: true,
                          child: well,
                        )
                      : ExcludeSemantics(child: well);
                }
                return Semantics(
                  button: true,
                  selected: active == place,
                  label: slotLabel?.call(place),
                  excludeSemantics: true,
                  onTap: () => onSlot!(place),
                  child: Material(
                    type: MaterialType.transparency,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(radius),
                      onTap: () => onSlot!(place),
                      child: well,
                    ),
                  ),
                );
              }),
            ),
        // Pieces of a line are too low for a mark of their own.
        if (tray != null && look != null && at.isNotEmpty)
          Positioned(
            left: rtl ? tray.left - 6 : null,
            right: rtl ? null : space.width - tray.right - 6,
            top: tray.top - 14,
            child: ExcludeSemantics(
              child: VerdictSeal(look!(0) == PieceLook.right, 1, 34),
            ),
          ),
        for (final (sign, rect) in signs)
          Positioned.fromRect(
            rect: rect,
            child: PieceText(
              sign,
              color: tone.ink,
              size: 32,
              pad: EdgeInsets.zero,
            ),
          ),
        for (final rect in homes)
          Positioned.fromRect(
            rect: rect,
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: PlayWell(radius: radius),
            ),
          ),
        // Placed pieces are painted last, above the ones at home.
        for (var i = 0; i < n; i++)
          if (!placeOf.containsKey(i)) piece(i),
        for (final i in at)
          if (i != null) piece(i),
        if (active != null && at[active!] != null)
          Positioned.fromRect(
            rect: slots[active!].inflate(3),
            child: IgnorePointer(
              child: _ringed(const SizedBox.expand(), true, tone),
            ),
          ),
      ],
    );
  }

  /// A ring round a place that is chosen or about to take a piece.
  static Widget _ringed(Widget child, bool on, PlayTone tone) => DecoratedBox(
    position: DecorationPosition.foreground,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      border: on
          ? Border.all(color: tone.focus, width: 3)
          : const Border.fromBorderSide(BorderSide.none),
    ),
    child: child,
  );
}
