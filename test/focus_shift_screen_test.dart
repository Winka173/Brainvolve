import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/attention/focus_shift_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese 200% changes criteria and explains a previous-rule lure',
    (tester) async {
      final semantics = tester.ensureSemantics();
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
          home: FocusShiftScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      expect(find.text('Khớp Hình dạng · Hình vuông'), findsOneWidget);
      await _tap(tester, find.bySemanticsLabel(RegExp(r'^Thẻ 2 · Hình vuông')));
      await _tap(tester, find.text(copy.sequenceNextRound));
      expect(find.text('Khớp Họa tiết · Sọc'), findsOneWidget);
      expect(find.text(copy.focusShiftChanged), findsOneWidget);
      await _tap(tester, find.bySemanticsLabel(RegExp(r'^Thẻ 3 · Hình vuông')));
      expect(find.bySemanticsLabel(RegExp('Đáp án · Thẻ 1')), findsOneWidget);
      expect(
        find.text('Thẻ đã chọn khớp tiêu chí trước · Hình dạng = Hình vuông.'),
        findsOneWidget,
      );
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeFocusShift(), isNull);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    },
  );
}

Future<void> _tap(WidgetTester tester, Finder control) async {
  if (control.evaluate().isEmpty) await tester.scrollUntilVisible(control, 210);
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
