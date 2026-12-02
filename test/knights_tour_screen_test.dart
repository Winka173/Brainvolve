import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/logic/knights_tour_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Vietnamese 200% labels legal cells, position and undo effort', (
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
        home: KnightsTourScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await _tap(tester, find.text(copy.tutorial));
    expect(
      find.bySemanticsLabel('E1 · Quân mã ở đây · lượt 1'),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel('D1 · Bị chặn'), findsOneWidget);
    final first = find.bySemanticsLabel('D3 · Nước hợp lệ');
    expect(first, findsOneWidget);
    final activeSquare = find.byKey(const ValueKey('D3'));
    final blockedSquare = find.byKey(const ValueKey('D1'));
    expect(tester.getSize(activeSquare), tester.getSize(blockedSquare));
    await _tap(tester, first);
    expect(
      find.bySemanticsLabel('D3 · Quân mã ở đây · lượt 2'),
      findsOneWidget,
    );
    expect(find.text('Đã ghé 2/16 ô'), findsOneWidget);
    await _tap(tester, find.text(copy.knightsTourUndo));
    expect(find.text('Đã ghé 1/16 ô'), findsOneWidget);
    expect(find.text(copy.knightsTourEffort(1, 15)), findsOneWidget);
    expect(await store.activeKnightsTour(), isNull);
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
