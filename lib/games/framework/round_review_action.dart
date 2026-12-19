import 'package:flutter/material.dart';

/// Keeps the primary review action visible as the board and explanation scroll.
class RoundReviewAction extends StatelessWidget {
  const RoundReviewAction({super.key, required this.button});

  final Widget button;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    minimum: const EdgeInsets.fromLTRB(16, 8, 16, 12),
    child: Align(
      alignment: Alignment.center,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: SizedBox(width: double.infinity, child: button),
      ),
    ),
  );
}
