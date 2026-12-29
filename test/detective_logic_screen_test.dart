import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/logic/detective_logic_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese 200% grades a corroborated verdict and its citations',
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
          home: DetectiveLogicScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      expect(find.text('Tấm thẻ hoa lan'), findsOneWidget);
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, copy.detectiveLogicCheck),
            )
            .onPressed,
        isNull,
      );
      await _tap(
        tester,
        find.bySemanticsLabel(RegExp(r'^Chứng cứ 1 · Sổ cửa')),
      );
      await _tap(
        tester,
        find.bySemanticsLabel(RegExp(r'^Chứng cứ 3 · Thẻ đã đối chiếu')),
      );
      await _tap(tester, find.bySemanticsLabel(RegExp(r'^Hồ sơ Robin ·')));
      await _tap(tester, find.text(copy.detectiveLogicCheck));
      expect(find.text('Kết luận · Robin · 100/100'), findsOneWidget);
      expect(find.text(copy.detectiveLogicProofSupported), findsOneWidget);
      expect(await store.activeDetectiveLogic(), isNull);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    },
  );
}

Future<void> _tap(WidgetTester tester, Finder control) async {
  if (control.evaluate().isEmpty) await tester.scrollUntilVisible(control, 235);
  await tester.ensureVisible(control);
  // A long clue is taller than its tray, so not its middle.
  await tester.tapAt(tester.getTopLeft(control) + const Offset(30, 24));
  await tester.pumpAndSettle();
}
