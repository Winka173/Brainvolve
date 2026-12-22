import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/framework/play/play.dart';
import 'package:cognivia/games/logic/logic_gates_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese 200% connects a circuit and labels every graded row',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      await tester.binding.setSurfaceSize(const Size(320, 900));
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
          home: LogicGatesScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, copy.tutorial);
      expect(find.bySemanticsLabel('A 1, B 1 · Đích 0'), findsOneWidget);
      await _tap(tester, 'Thêm VÀ');
      await _tap(tester, 'A');
      expect(find.text(copy.logicGatesPickSecond('VÀ', 'A')), findsOneWidget);
      await _tap(tester, 'B');
      await _tap(tester, 'Thêm KHÔNG');
      await _tap(tester, 'G1');
      await _tap(tester, 'Nối đầu ra');
      await _tap(tester, 'G2');
      await _tap(tester, 'Kiểm tra mạch');
      expect(find.text('Khớp 4/4 hàng'), findsOneWidget);
      expect(
        find.bySemanticsLabel('A 1, B 1 · Đích 0 · Đầu ra 0 · Khớp'),
        findsOneWidget,
      );
      await _tap(tester, copy.practiceDone);
      expect(await store.activeLogicGates(), isNull);
      expect(tester.takeException(), isNull);
      semantics.dispose();
    },
  );
}

Future<void> _tap(WidgetTester tester, String label) async {
  final control =
      find
          .byWidgetPredicate(
            (widget) => widget is PlayPiece && widget.label == label,
          )
          .evaluate()
          .isEmpty
      ? find.text(label)
      : find.byWidgetPredicate(
          (widget) => widget is PlayPiece && widget.label == label,
        );
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
