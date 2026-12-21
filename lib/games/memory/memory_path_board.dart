import 'dart:math' as math;

import '../framework/candy_mark.dart';
import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import 'memory_path_rules.dart';

class MemoryPathBoard extends StatelessWidget {
  const MemoryPathBoard({
    super.key,
    required this.puzzle,
    required this.route,
    this.run,
    this.act,
  });

  final MemoryPathPuzzle puzzle;
  final List<int> route;
  final MemoryPathRun? run;
  final ValueChanged<String>? act;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    const gap = 4.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final dimension = math.min(418.0, constraints.maxWidth);
        final side = puzzle.side;
        final tile = (dimension - (side - 1) * gap) / side;
        return Align(
          alignment: AlignmentDirectional.centerStart,
          child: SizedBox.square(
            dimension: dimension,
            child: Stack(
              children: [
                for (var index = 0; index < side * side; index++)
                  Positioned(
                    left: index % side * (tile + gap),
                    top: index ~/ side * (tile + gap),
                    width: tile,
                    height: tile,
                    child: _cell(context, index),
                  ),
                if (route.length > 1)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _RouteConnections(
                          side: side,
                          route: route,
                          tile: tile,
                          gap: gap,
                          color: colors.primary,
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

  Widget _cell(BuildContext context, int index) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final position = route.indexOf(index);
    final obstacle = puzzle.blocked.contains(index);
    final caption = copy.memoryPathCoordinate(
      index ~/ puzzle.side + 1,
      index % puzzle.side + 1,
    );
    final label = position >= 0
        ? copy.memoryPathKnown(position + 1, caption)
        : obstacle
        ? copy.memoryPathObstacle(caption)
        : caption;
    final cellAction = index.toRadixString(36);
    final available = run?.canApply(cellAction) ?? false;
    final onPressed = available && act != null ? () => act!(cellAction) : null;
    final fill = position >= 0
        ? colors.primaryContainer
        : obstacle
        ? colors.surfaceContainerHighest
        : colors.surfaceContainerLow;
    final line = available
        ? colors.primary
        : position >= 0
        ? colors.primary.withValues(alpha: .75)
        : colors.outlineVariant;
    final shape = RoundedRectangleBorder(
      side: BorderSide(color: line, width: available ? 1.5 : 1),
      borderRadius: BorderRadius.circular(9),
    );
    final child = Center(
      child: position == 0
          ? Icon(
              Icons.flag_outlined,
              color: colors.onPrimaryContainer,
              size: 20,
            )
          : position > 0
          ? Text(
              (position + 1).toString(),
              style: theme.textTheme.labelLarge?.copyWith(
                color: colors.onPrimaryContainer,
                fontWeight: FontWeight.w700,
              ),
            )
          : obstacle
          ? Icon(CandyIcons.cross, color: colors.onSurfaceVariant, size: 18)
          : const SizedBox.shrink(),
    );
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: label,
      button: run != null,
      enabled: run == null ? null : onPressed != null,
      onTap: onPressed,
      child: run == null
          ? Material(shape: shape, color: fill, child: child)
          : OutlinedButton(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                side: shape.side,
                shape: shape,
                backgroundColor: fill,
                disabledBackgroundColor: fill,
              ),
              child: child,
            ),
    );
  }
}

class _RouteConnections extends CustomPainter {
  const _RouteConnections({
    required this.side,
    required this.route,
    required this.tile,
    required this.gap,
    required this.color,
  });

  final int side;
  final List<int> route;
  final double tile;
  final double gap;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    Offset center(int position) => Offset(
      position % side * (tile + gap) + tile / 2,
      position ~/ side * (tile + gap) + tile / 2,
    );

    for (var index = 1; index < route.length; index++) {
      final from = center(route[index - 1]);
      final to = center(route[index]);
      canvas.drawLine(
        Offset.lerp(from, to, .39)!,
        Offset.lerp(from, to, .61)!,
        pen,
      );
    }
  }

  @override
  bool shouldRepaint(_RouteConnections oldDelegate) =>
      !identical(route, oldDelegate.route) ||
      side != oldDelegate.side ||
      tile != oldDelegate.tile ||
      color != oldDelegate.color;
}
