import 'package:flutter/material.dart';

import '../speed/color_rush_screen.dart';
import '../speed/flash_compare_rules.dart';

/// One colour-and-shape token as large as its place allows.
class TokenPicture extends StatelessWidget {
  const TokenPicture(this.token, {super.key, this.color});

  final RushCategory token;

  /// Where colour and shape vary separately.
  final Color? color;

  @override
  Widget build(BuildContext context) =>
      FittedBox(child: RushToken(token, size: 100, color: color));
}

/// A square of tokens without cells, for a piece.
class TokenPatch extends StatelessWidget {
  const TokenPatch(this.size, this.tokens, {super.key});

  final int size;

  /// Row by row; null leaves a small dot.
  final List<RushCategory?> tokens;

  @override
  Widget build(BuildContext context) => Center(
    child: AspectRatio(
      aspectRatio: 1,
      child: Column(
        children: [
          for (var r = 0; r < size; r++)
            Expanded(
              child: Row(
                textDirection: TextDirection.ltr,
                children: [
                  for (var c = 0; c < size; c++)
                    Expanded(
                      child: switch (tokens[r * size + c]) {
                        final token? => TokenPicture(token),
                        null => FractionallySizedBox(
                          widthFactor: .16,
                          heightFactor: .16,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Theme.of(
                                context,
                              ).colorScheme.outlineVariant,
                            ),
                          ),
                        ),
                      },
                    ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

/// One to three equal tokens side by side.
class CardPicture extends StatelessWidget {
  const CardPicture(this.card, {super.key});

  final FlashCard card;

  @override
  Widget build(BuildContext context) => FittedBox(
    child: SizedBox(
      width: const [130.0, 200.0, 290.0][card.count - 1],
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < card.count; i++)
            RushToken(card.shape, size: 96, color: rushColors[card.colour]),
        ],
      ),
    ),
  );
}
