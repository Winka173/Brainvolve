import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/logic/set_theory_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Vietnamese 200% annotates extra and missing members', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    await tester.binding.setSurfaceSize(const Size(320, 800));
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
        home: SetTheoryScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await _tap(tester, find.text(copy.tutorial));
    expect(find.text('(A ∩ B)'), findsOneWidget);
    await _tap(tester, find.widgetWithText(OutlinedButton, '3'));
    await _tap(tester, find.widgetWithText(OutlinedButton, '5'));
    expect(find.text('Đã chọn 2 phần tử'), findsOneWidget);
    await _tap(tester, find.text('Kiểm tra tập hợp'));
    expect(find.text('Tập đúng · {3, 7}'), findsOneWidget);
    expect(find.bySemanticsLabel('Phần tử 5 · Thừa'), findsOneWidget);
    expect(find.bySemanticsLabel('Phần tử 7 · Thiếu'), findsOneWidget);
    await _tap(tester, find.text(copy.practiceDone));
    expect(await store.activeSetTheory(), isNull);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}

Future<void> _tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
