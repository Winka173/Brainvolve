import 'package:cognivia/games/framework/session_storage_notice.dart';
import 'package:cognivia/games/framework/session_storage_state.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final copy = lookupAppLocalizations(const Locale('en'));

  Future<List<String>> pump(
    WidgetTester tester,
    SessionSaveStatus status, {
    VoidCallback? retry,
    String? label,
    bool busy = false,
    VoidCallback? reload,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SessionStorageNotice(
            status: status,
            reload: reload ?? () {},
            retry: retry,
            retryLabel: label,
            busy: busy,
          ),
        ),
      ),
    );
    return [
      for (final e in find.byType(TextButton).evaluate())
        ((e.widget as TextButton).child as Text).data!,
    ];
  }

  testWidgets('unavailable and changed storage offer a reload', (tester) async {
    var reloads = 0;
    for (final status in [
      SessionSaveStatus.unavailable,
      SessionSaveStatus.changed,
    ]) {
      expect(await pump(tester, status, reload: () => reloads++), [
        copy.reloadSession,
      ]);
      await tester.tap(find.text(copy.reloadSession));
    }
    expect(reloads, 2);
    expect(find.text(copy.storageChanged), findsOneWidget);
  });

  testWidgets('a failed write retries with its own label or none', (
    tester,
  ) async {
    var retries = 0;
    expect(
      await pump(tester, SessionSaveStatus.failed, retry: () => retries++),
      [copy.retrySavingProgress],
    );
    expect(
      await pump(
        tester,
        SessionSaveStatus.failed,
        retry: () => retries++,
        label: copy.retrySaveAnswer,
      ),
      [copy.retrySaveAnswer],
    );
    await tester.tap(find.text(copy.retrySaveAnswer));
    expect(retries, 1);
    expect(await pump(tester, SessionSaveStatus.failed), isEmpty);
    expect(find.text(copy.storageWriteFailed), findsOneWidget);
  });

  testWidgets('buttons are disabled while storage is busy', (tester) async {
    await pump(tester, SessionSaveStatus.failed, retry: () {}, busy: true);
    expect(
      tester.widget<TextButton>(find.byType(TextButton)).onPressed,
      isNull,
    );
  });
}
