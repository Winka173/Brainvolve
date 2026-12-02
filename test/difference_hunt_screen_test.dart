import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/attention/difference_hunt_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Vietnamese 200% shares selected locations across both scenes', (
    tester,
  ) async {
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
        home: DifferenceHuntScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await _tap(tester, find.text(copy.tutorial));
    final grade = find.widgetWithText(FilledButton, copy.differenceHuntCheck);
    expect(tester.widget<FilledButton>(grade).onPressed, isNull);
    await _tap(tester, find.bySemanticsLabel('Cảnh A · B1 · 1 viên đá'));
    expect(find.text(copy.differenceHuntSelected(1, 2)), findsOneWidget);
    await _tap(tester, find.widgetWithText(ChoiceChip, 'Cảnh B'));
    expect(find.bySemanticsLabel('Cảnh B · B1 · Đèn có 1 khe'), findsOneWidget);
    await _tap(tester, find.bySemanticsLabel('Cảnh B · B2 · 2 viên đá'));
    await _tap(tester, grade);
    expect(find.text('Tìm đúng 2/2 điểm khác biệt'), findsOneWidget);
    expect(
      find.text('B2 · Đổi từ Ô đất trống thành 2 viên đá.'),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel('Cảnh B · B2 · 2 viên đá · Tìm đúng khác biệt'),
      findsOneWidget,
    );
    await _tap(tester, find.text(copy.practiceDone));
    expect(await store.activeDifferenceHunt(), isNull);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}

Future<void> _tap(WidgetTester tester, Finder control) async {
  if (control.evaluate().isEmpty) await tester.scrollUntilVisible(control, 210);
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
