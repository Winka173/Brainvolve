import 'dart:async';

import 'package:flutter/material.dart';

import 'choice_training_screen.dart';

/// Keeps a study board concealed while its recall interval elapses.
class HiddenStudyInterval extends StatefulWidget {
  const HiddenStudyInterval({
    super.key,
    required this.duration,
    required this.heading,
    required this.waiting,
    required this.ready,
    required this.revealLabel,
    required this.reveal,
  });

  final Duration duration;
  final String heading;
  final String waiting;
  final String ready;
  final String revealLabel;
  final VoidCallback? reveal;

  @override
  State<HiddenStudyInterval> createState() => _HiddenStudyIntervalState();
}

class _HiddenStudyIntervalState extends State<HiddenStudyInterval> {
  late final Timer _timer;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.duration, () => setState(() => _ready = true));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SizedBox(height: 16),
      const Icon(Icons.visibility_off_outlined, size: 46),
      const SizedBox(height: 12),
      Center(child: ChoiceHeading(widget.heading)),
      const SizedBox(height: 8),
      Semantics(
        liveRegion: true,
        child: Text(
          _ready ? widget.ready : widget.waiting,
          textAlign: TextAlign.center,
        ),
      ),
      const SizedBox(height: 20),
      FilledButton(
        onPressed: _ready ? widget.reveal : null,
        child: Text(widget.revealLabel),
      ),
    ],
  );
}
