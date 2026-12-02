import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/logic/shape_deduction_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese 200% exposes selectable attributes and partial credit',
    (tester) async {
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      await tester.binding.setSurfaceSize(const Size(320, 820));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      const locale = Locale('vi');
      final copy = lookupAppLocalizations(locale);
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ShapeDeductionScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      final grade = find.widgetWithText(FilledButton, copy.shapeDeductionCheck);
      expect(tester.widget<FilledButton>(grade).onPressed, isNull);
      for (final value in [
        copy.dualMemorySquare,
        copy.memoryMatrixStripes,
        '2',
      ]) {
        await _tap(tester, find.widgetWithText(OutlinedButton, value));
      }
      await _tap(tester, grade);
      expect(find.text('Đúng 2/3 đặc điểm'), findsOneWidget);
      expect(find.text('Số lượng · Đúng là 1 · Bạn chọn 2.'), findsOneWidget);
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeShapeDeduction(), isNull);
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> _tap(WidgetTester tester, Finder control) async {
  if (control.evaluate().isEmpty) {
    await tester.scrollUntilVisible(control, 250);
  }
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
