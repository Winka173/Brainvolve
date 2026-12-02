import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/attention/attention_switch_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese at 200% distinguishes alternate cues and opposing answers',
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
          home: AttentionSwitchScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      expect(find.text(copy.attentionSwitchArrowRule), findsOneWidget);
      expect(find.text(copy.attentionSwitchChanged), findsNothing);
      await _tap(tester, find.text(copy.attentionSwitchShow));
      expect(
        find.bySemanticsLabel(
          copy.attentionSwitchArrow(copy.attentionSwitchLeft),
        ),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(
          copy.attentionSwitchDotCluster(copy.attentionSwitchRight, 5),
        ),
        findsOneWidget,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();
      expect(
        find.text(copy.attentionSwitchAnswer(copy.attentionSwitchLeft)),
        findsOneWidget,
      );
      await _tap(tester, find.text(copy.sequenceNextRound));
      expect(find.text(copy.attentionSwitchDotsRule), findsOneWidget);
      expect(find.text(copy.attentionSwitchChanged), findsOneWidget);
      await _tap(tester, find.text(copy.attentionSwitchShow));
      await _tap(tester, find.text(copy.attentionSwitchLeft));
      expect(
        find.text(copy.attentionSwitchPicked(copy.attentionSwitchLeft)),
        findsOneWidget,
      );
      expect(
        find.text(copy.attentionSwitchAnswer(copy.attentionSwitchRight)),
        findsOneWidget,
      );
      expect(
        find.text(
          copy.attentionSwitchConflictInfo(
            copy.attentionSwitchLeft,
            copy.attentionSwitchRight,
          ),
        ),
        findsOneWidget,
      );
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeAttentionSwitch(), isNull);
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
