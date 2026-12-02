import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/logic/boolean_challenge_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Vietnamese 200% explains the result of a negated operand', (
    tester,
  ) async {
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
        home: BooleanChallengeScreen(initialSeed: 61, store: store),
      ),
    );
    await tester.pumpAndSettle();
    await _tap(tester, find.text(copy.tutorial));
    expect(
      find.text(copy.booleanChallengeValue('A', copy.booleanChallengeTrue)),
      findsOneWidget,
    );
    expect(
      find.text(copy.booleanChallengeValue('B', copy.booleanChallengeFalse)),
      findsOneWidget,
    );
    await _tap(
      tester,
      find.widgetWithText(OutlinedButton, copy.booleanChallengeFalse),
    );
    expect(
      find.text(copy.booleanChallengeExpected(copy.booleanChallengeTrue)),
      findsOneWidget,
    );
    expect(
      find.text(
        copy.booleanChallengeValue(
          '${copy.booleanChallengeNot} B',
          copy.booleanChallengeTrue,
        ),
      ),
      findsOneWidget,
    );
    await _tap(tester, find.text(copy.practiceDone));
    expect(await store.activeBooleanChallenge(), isNull);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
