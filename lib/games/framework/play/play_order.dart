import 'package:flutter/material.dart';

import 'play_piece.dart';
import 'play_text.dart';
import 'play_tone.dart';

/// One piece of a [PlayOrder].
typedef OrderItem = ({
  Object key,
  String text,
  IconData? icon,

  /// The place and the name, for screen readers.
  String label,
  String earlier,
  String later,
});

/// Pieces under each other to put in order: drag one, or move it a step with
/// its arrows.
class PlayOrder extends StatelessWidget {
  const PlayOrder({
    super.key,
    required this.items,
    required this.onMove,
    this.face,
    this.verdicts,
    this.direction,
  });

  final List<OrderItem> items;

  /// From one place to another; null once the board is judged.
  final void Function(int from, int to)? onMove;
  final Color? face;

  /// Whether each place holds the right piece.
  final List<bool>? verdicts;
  final TextDirection? direction;

  static double least(int count) => count * 59.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final height = (box.maxHeight / items.length).clamp(58.0, 78.0);
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: ReorderableListView.builder(
            shrinkWrap: true,
            primary: false,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            itemExtent: height,
            itemCount: items.length,
            onReorderItem: (from, to) => onMove?.call(from, to),
            proxyDecorator: (child, _, _) =>
                Material(type: MaterialType.transparency, child: child),
            itemBuilder: (context, i) => KeyedSubtree(
              key: ValueKey(items[i].key),
              child: _row(context, i),
            ),
          ),
        ),
      );
    },
  );

  Widget _row(BuildContext context, int i) {
    final tone = PlayTheme.of(context);
    final item = items[i];
    final right = verdicts?[i];
    final ink = right == null ? PlayTone.onFace : PlayTone.onVerdict;
    final touch = switch (Theme.of(context).platform) {
      TargetPlatform.android ||
      TargetPlatform.iOS ||
      TargetPlatform.fuchsia => true,
      _ => false,
    };
    final name = MouseRegion(
      cursor: onMove == null ? MouseCursor.defer : SystemMouseCursors.grab,
      child: Semantics(
        container: true,
        label: item.label,
        excludeSemantics: true,
        child: ColoredBox(
          color: Colors.transparent,
          child: Row(
            children: [
              const SizedBox(width: 12),
              if (right != null)
                VerdictMark(right, 1, ink, 22)
              else
                Icon(
                  item.icon ?? Icons.drag_indicator_rounded,
                  color: ink,
                  size: 24,
                ),
              const SizedBox(width: 6),
              Expanded(
                child: PieceText(
                  item.text,
                  color: ink,
                  size: 26,
                  direction: direction,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    Widget arrow(IconData icon, String label, int to) => Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: label,
        excludeSemantics: true,
        onTap: onMove != null && to >= 0 && to < items.length
            ? () => onMove!(i, to)
            : null,
        child: IconButton(
          constraints: const BoxConstraints.tightFor(width: 48, height: 48),
          padding: EdgeInsets.zero,
          color: PlayTone.onFace,
          disabledColor: PlayTone.onFace.withValues(alpha: .25),
          onPressed: onMove != null && to >= 0 && to < items.length
              ? () => onMove!(i, to)
              : null,
          icon: Icon(icon, size: 30),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: CustomPaint(
        painter: SlabPainter(
          face: right == null
              ? face ?? tone.faces.first
              : right
              ? PlayTone.right
              : PlayTone.wrong,
          depth: 5,
          radius: 14,
          outline: tone.outline,
        ),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 5),
          child: Row(
            children: [
              Expanded(
                child: onMove == null
                    ? name
                    : touch
                    ? ReorderableDelayedDragStartListener(index: i, child: name)
                    : ReorderableDragStartListener(index: i, child: name),
              ),
              if (verdicts == null && onMove != null) ...[
                arrow(Icons.keyboard_arrow_up_rounded, item.earlier, i - 1),
                arrow(Icons.keyboard_arrow_down_rounded, item.later, i + 1),
              ] else
                const SizedBox(width: 40),
            ],
          ),
        ),
      ),
    );
  }
}
