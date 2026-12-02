import 'package:cognivia/games/framework/timed_exposure.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('concealment is sent once when a busy checkpoint unlocks', (
    tester,
  ) async {
    Widget display(VoidCallback? hide) => Directionality(
      textDirection: TextDirection.ltr,
      child: TimedExposure(
        duration: const Duration(milliseconds: 1200),
        visible: const Text('Cue'),
        concealed: const Text('Concealed'),
        hide: hide,
      ),
    );
    var closed = 0;
    await tester.pumpWidget(display(null));
    expect(find.text('Cue'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.text('Concealed'), findsOneWidget);
    expect(closed, 0);
    await tester.pumpWidget(display(() => closed++));
    expect(closed, 1);
    await tester.pumpWidget(display(() => closed++));
    expect(closed, 1);
  });
}
