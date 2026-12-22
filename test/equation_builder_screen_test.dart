import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/math/equation_builder_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/shown.dart';

void main() {
  testWidgets('Vietnamese at 200% assembles and checks two expressions', (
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
        home: EquationBuilderScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await _tap(tester, find.text(copy.tutorial));
    final first = copy.equationBuilderSlot(
      1,
      copy.equationBuilderNumber,
      copy.equationBuilderEmpty,
    );
    expect(find.bySemanticsLabel(first), findsOneWidget);
    await _tap(tester, find.bySemanticsLabel(copy.equationBuilderTile(4, '2')));
    final selected = copy.equationBuilderSlot(
      1,
      copy.equationBuilderNumber,
      '2',
    );
    expect(find.bySemanticsLabel(selected), findsOneWidget);
    expect(shown(copy.equationBuilderChooseOperator), findsWidgets);
    for (final (id, value) in [
      (2, copy.equationBuilderAdd),
      (1, '5'),
      (3, '8'),
      (5, copy.equationBuilderSubtract),
      (6, '1'),
    ]) {
      await _tap(
        tester,
        find.bySemanticsLabel(copy.equationBuilderTile(id, value)),
      );
    }
    await _tap(tester, find.text(copy.equationBuilderCheck));
    expect(shown(copy.equationBuilderValues('7', '7')), findsWidgets);
    await _tap(tester, find.text(copy.practiceDone));
    expect(await store.activeEquationBuilder(), isNull);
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
