import 'package:flutter/material.dart';

/// A thin progress line over the top edge of [child] while [busy]. It lies
/// over the list instead of being its first row, which would push every row
/// down, and make a scrolled list lose its place, at each short save.
class BusyOver extends StatelessWidget {
  const BusyOver({
    super.key,
    required this.busy,
    required this.label,
    required this.child,
  });

  final bool busy;
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      child,
      if (busy)
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          child: LinearProgressIndicator(semanticsLabel: label),
        ),
    ],
  );
}
