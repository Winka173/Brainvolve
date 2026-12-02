import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/attention/peripheral_focus_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese 200% exposes zone controls without revealing their signals',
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
          home: PeripheralFocusScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      await _tap(tester, find.text(copy.peripheralFocusShow));
      final signal = copy.peripheralFocusTraits('Hình thoi', 'Sọc');
      final rightGlyph = find.bySemanticsLabel(
        copy.peripheralFocusVisible(copy.peripheralFocusRight, signal),
      );
      expect(rightGlyph, findsOneWidget);
      await _tap(tester, find.text(copy.peripheralFocusHide));
      expect(rightGlyph, findsNothing);
      await _tap(tester, find.bySemanticsLabel(copy.peripheralFocusLeft));
      expect(
        find.bySemanticsLabel(
          copy.peripheralFocusSelected(copy.peripheralFocusLeft),
        ),
        findsOneWidget,
      );
      await _tap(tester, find.bySemanticsLabel(copy.peripheralFocusRight));
      await _tap(tester, find.text(copy.peripheralFocusCheck));
      expect(find.text(copy.peripheralFocusIncorrect), findsOneWidget);
      expect(
        find.bySemanticsLabel(
          copy.peripheralFocusReviewed(
            copy.peripheralFocusRight,
            signal,
            copy.peripheralFocusHit,
          ),
        ),
        findsOneWidget,
      );
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activePeripheralFocus(), isNull);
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
