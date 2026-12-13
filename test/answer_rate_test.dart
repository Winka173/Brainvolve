import 'dart:math' as math;

import 'package:cognivia/core/audio/feedback_audio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('right answers in a row rise a semitone each, capped at seven', () {
    final mid = _Fixed(.5); // no jitter at the midpoint
    double rate(int combo) =>
        FeedbackAudio.answerRate(correct: true, combo: combo, random: mid);
    expect(rate(1), closeTo(1, 1e-9));
    expect(rate(2), closeTo(math.pow(2, 1 / 12), 1e-9));
    expect(rate(8), closeTo(math.pow(2, 7 / 12), 1e-9));
    expect(rate(20), rate(8));
    expect(
      FeedbackAudio.answerRate(correct: false, combo: 5, random: mid),
      closeTo(1, 1e-9),
    );
  });

  test('every sound varies by at most 3 percent', () {
    for (final v in [0.0, .999]) {
      final r = FeedbackAudio.answerRate(
        correct: true,
        combo: 1,
        random: _Fixed(v),
      );
      expect(r, inInclusiveRange(.97, 1.03));
    }
  });
}

final class _Fixed implements math.Random {
  _Fixed(this.value);
  final double value;
  @override
  double nextDouble() => value;
  @override
  bool nextBool() => false;
  @override
  int nextInt(int max) => 0;
}
