import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/logic/rule_discovery_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Vietnamese 200% distinguishes examples, guesses and the rule', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final store = MemorySqlStore(NativeDatabase.memory());
    addTearDown(store.close);
    await tester.binding.setSurfaceSize(const Size(320, 790));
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
        home: RuleDiscoveryScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await _tap(tester, find.text(copy.tutorial));
    expect(
      find.bySemanticsLabel(
        'Ví dụ 1 · Không khớp Hình dạng = Hình tròn · Họa tiết = Sọc · Số lượng = 1',
      ),
      findsOneWidget,
    );
    final grade = find.widgetWithText(FilledButton, copy.ruleDiscoveryCheck);
    expect(tester.widget<FilledButton>(grade).onPressed, isNull);
    await _tap(tester, find.bySemanticsLabel('Thẻ 1 · Khớp'));
    await _tap(tester, find.bySemanticsLabel('Thẻ 2 · Khớp'));
    await _tap(tester, grade);
    expect(
      find.bySemanticsLabel(RegExp('Phân loại đúng 1/2 thẻ')),
      findsOneWidget,
    );
    expect(find.text('Cần đúng điều kiện Họa tiết = Chấm.'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('Đúng là Không khớp. Bạn chọn Khớp.')),
      findsOneWidget,
    );
    await _tap(tester, find.text(copy.practiceDone));
    expect(await store.activeRuleDiscovery(), isNull);
    expect(tester.takeException(), isNull);
    semantics.dispose();
  });
}

Future<void> _tap(WidgetTester tester, Finder control) async {
  if (control.evaluate().isEmpty) await tester.scrollUntilVisible(control, 230);
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
