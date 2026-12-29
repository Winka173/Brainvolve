import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../framework/play/play.dart';
import 'memory_matrix_grid.dart';
import 'memory_matrix_rules.dart';

/// A card described by its traits: some equal shapes with a texture in a
/// single or a double frame and, where the game has them, a size and a badge.
class TraitEmblem extends StatelessWidget {
  const TraitEmblem({
    super.key,
    required this.shape,
    required this.texture,
    required this.quantity,
    required this.ink,
    this.frames = 1,
    this.large,
    this.badge,
    this.pad = 9,
    this.most = 72,
  });

  final MatrixShape shape;
  final MatrixTexture texture;
  final int quantity, frames;

  /// Null where size says nothing; the shapes then fill the card.
  final bool? large;
  final String? badge;
  final Color ink;
  final double pad;

  /// The largest shape. Where size is a trait it must be one that every
  /// card of the board has room for, or large and small cannot be told apart.
  final double most;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final small = box.biggest.shortestSide < 72;
      final line = small ? 2.0 : 2.5, room = small ? 3.0 : 5.0;
      Widget frame(double radius, Widget child) => DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: ink, width: line),
          borderRadius: BorderRadius.circular(radius),
        ),
        child: Padding(padding: EdgeInsets.all(room), child: child),
      );
      final shapes = LayoutBuilder(
        builder: (context, box) {
          // Every card of a game has room for the same shapes, so large and
          // small can be compared.
          final count = large == null ? quantity : 2;
          final extra = badge == null ? 0.0 : .7;
          final beside = math.min(
            box.maxHeight,
            box.maxWidth / (count + extra),
          );
          final under = math.min(
            box.maxHeight / (1 + extra),
            box.maxWidth / count,
          );
          final tall = under > beside;
          final unit = math.min(math.max(beside, under), most);
          final side = unit * (large == false ? .58 : .98);
          return Flex(
            direction: tall ? Axis.vertical : Axis.horizontal,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var item = 0; item < quantity; item++)
                    SizedBox.square(
                      dimension: side,
                      child: FittedBox(
                        child: MemoryMatrixToken(
                          shape: shape,
                          texture: texture,
                          ink: ink,
                        ),
                      ),
                    ),
                ],
              ),
              if (badge case final badge?)
                SizedBox(
                  width: unit * .7,
                  height: unit * .7,
                  child: FigureText(badge, ink),
                ),
            ],
          );
        },
      );
      return Padding(
        padding: EdgeInsets.all(small ? math.min(pad, 3) : pad),
        child: SizedBox.expand(
          child: frame(
            small ? 8 : 12,
            frames == 1 ? shapes : frame(small ? 5 : 7, shapes),
          ),
        ),
      );
    },
  );
}
