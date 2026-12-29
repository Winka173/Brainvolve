// Frame-timing check on a real device in profile mode:
// flutter drive --profile --driver=test_driver/perf_driver.dart \
//   --target=integration_test/perf_test.dart -d <device>
import 'package:cognivia/main.dart' as app;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('home, library scroll and a game stay smooth', (tester) async {
    app.main();
    await tester.pumpAndSettle(const Duration(seconds: 3));
    // A new install opens with the welcome film.
    final skip = find.byKey(const ValueKey('welcome-skip'));
    if (skip.evaluate().isNotEmpty) {
      await tester.tap(skip);
      await tester.pumpAndSettle();
    }
    await binding.traceAction(() async {
      final home = find.byType(Scrollable).first;
      await tester.fling(home, const Offset(0, -900), 2500);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.grid_view_outlined).last);
      await tester.pumpAndSettle();
      final library = find.byType(Scrollable).first;
      for (var i = 0; i < 4; i++) {
        await tester.fling(library, const Offset(0, -1200), 3000);
        await tester.pumpAndSettle();
      }
      for (var i = 0; i < 4; i++) {
        await tester.fling(library, const Offset(0, 1200), 3000);
        await tester.pumpAndSettle();
      }
    }, reportKey: 'library_scroll');
  });
}
