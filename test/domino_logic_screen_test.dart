import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/logic/domino_logic_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/shown.dart';

void main() {
  testWidgets('Vietnamese 200% exposes pip targets and spatial placement', (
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
        home: DominoLogicScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await _tap(tester, find.text(copy.tutorial));
    expect(find.bySemanticsLabel('A1 · Đích 1 · Trống'), findsOneWidget);
    expect(find.bySemanticsLabel('A1 và B1 cần khác số chấm'), findsOneWidget);
    final grade = find.widgetWithText(FilledButton, copy.dominoLogicCheck);
    expect(tester.widget<FilledButton>(grade).onPressed, isNull);
    for (final (tile, first, second) in [
      ('Quân 1 · 0 và 2', 'C1 · Không có đích · Trống', 'C2 · Đích 2 · Trống'),
      ('Quân 2 · 1 và 0', 'A1 · Đích 1 · Trống', 'B1 · Không có đích · Trống'),
      ('Quân 3 · 2 và 1', 'B2 · Không có đích · Trống', 'A2 · Đích 1 · Trống'),
    ]) {
      await _tap(tester, find.bySemanticsLabel(tile));
      await _tap(tester, find.bySemanticsLabel(first));
      await _tap(tester, find.bySemanticsLabel(second));
    }
    await _tap(tester, grade);
    expect(shown('Khớp 10/10 manh mối'), findsWidgets);
    expect(find.bySemanticsLabel('A1 · Đích 1 · Số chấm 1'), findsOneWidget);
    await _tap(tester, find.text(copy.practiceDone));
    expect(await store.activeDominoLogic(), isNull);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}

Future<void> _tap(WidgetTester tester, Finder control) async {
  if (control.evaluate().isEmpty) await tester.scrollUntilVisible(control, 220);
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
