import 'package:cognivia/games/framework/play/play.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// The timed look: what is shown, for how long, and what the game is told.
void main() {
  late List<String> told;
  setUp(() => told = []);

  Future<void> show(
    WidgetTester tester, {
    Object id = 1,
    int? ms = 500,
    int gap = 0,
    bool busy = false,
  }) => tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: PlayExposure(
        id: id,
        duration: ms == null ? null : Duration(milliseconds: ms),
        gap: Duration(milliseconds: gap),
        hide: busy ? null : () => told.add('$id'),
        builder: (context, shown) => Text(shown ? 'shown' : 'hidden'),
      ),
    ),
  );
  Future<void> wait(WidgetTester tester, int ms) =>
      tester.pump(Duration(milliseconds: ms));

  testWidgets('shows for its time, hides and tells once', (tester) async {
    await show(tester);
    await wait(tester, 499);
    expect(find.text('shown'), findsOneWidget);
    expect(told, isEmpty);
    await wait(tester, 1);
    expect(find.text('hidden'), findsOneWidget);
    expect(told, ['1']);
    await show(tester);
    await wait(tester, 2000);
    expect(told, ['1']);
  });

  testWidgets('waits out the gap, also when the board is rebuilt in it', (
    tester,
  ) async {
    await show(tester, gap: 200);
    await wait(tester, 500);
    expect(find.text('hidden'), findsOneWidget);
    await show(tester, gap: 200);
    await wait(tester, 199);
    expect(told, isEmpty);
    await wait(tester, 1);
    expect(told, ['1']);
  });

  testWidgets('keeps the news while the game is saving', (tester) async {
    await show(tester, busy: true);
    await wait(tester, 800);
    expect(told, isEmpty);
    await show(tester);
    await tester.pump();
    expect(told, ['1']);
  });

  testWidgets('a new id starts over and forgets the old clock', (tester) async {
    await show(tester);
    await wait(tester, 300);
    await show(tester, id: 2);
    await wait(tester, 300);
    expect(find.text('shown'), findsOneWidget);
    expect(told, isEmpty);
    await wait(tester, 200);
    expect(told, ['2']);
  });

  testWidgets('without a time nothing is shown or told', (tester) async {
    await show(tester, ms: null);
    await wait(tester, 1000);
    expect(find.text('hidden'), findsOneWidget);
    expect(told, isEmpty);
    await show(tester);
    expect(find.text('shown'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await wait(tester, 1000);
    expect(told, isEmpty);
  });
}
