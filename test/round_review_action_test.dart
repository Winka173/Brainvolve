import 'dart:math' as math;

import 'package:cognivia/games/framework/round_review_action.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + .05) / (math.min(la, lb) + .05);
}

void main() {
  test('feedback sheet text is readable for every outcome, light and dark', () {
    for (final outcome in RoundOutcome.values) {
      for (final brightness in Brightness.values) {
        final c = RoundReviewAction.palette(outcome, brightness);
        expect(
          _contrast(c.ink, c.sheet),
          greaterThan(4.5),
          reason: '$outcome $brightness',
        );
      }
    }
  });

  testWidgets('sheet shows the title and keeps the button usable', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: RoundReviewAction(
            outcome: RoundOutcome.right,
            title: 'Great!',
            button: FilledButton(
              onPressed: () => taps++,
              child: const Text('Next round'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Great!'), findsOneWidget);
    await tester.tap(find.text('Next round'));
    expect(taps, 1);
  });
}
