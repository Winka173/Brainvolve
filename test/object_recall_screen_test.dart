import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/core/storage/progress_backup.dart';
import 'package:cognivia/games/memory/object_recall_rules.dart';
import 'package:cognivia/games/memory/object_recall_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/recall_games.dart';

void main() {
  late MemorySqlStore store;
  setUp(() => store = MemorySqlStore(NativeDatabase.memory()));
  tearDown(() => store.close());

  testWidgets(
    'a Vietnamese narrow practice hides the studied objects until the delay',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 790));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _open(tester, store, const Locale('vi'));
      final copy = lookupAppLocalizations(const Locale('vi'));
      await _tap(tester, find.text(copy.tutorial));
      expect(find.bySemanticsLabel('Đèn lồng có hai vạch'), findsOneWidget);
      await pressOnly(tester, find.text(copy.objectRecallHide));
      expect(find.bySemanticsLabel('Đèn lồng có hai vạch'), findsNothing);
      expect(
        tester.widget<FilledButton>(_button(copy.objectRecallReveal)).onPressed,
        isNull,
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        tester.widget<FilledButton>(_button(copy.objectRecallReveal)).onPressed,
        isNull,
      );
      await tester.pump(const Duration(milliseconds: 600));
      await _tap(tester, find.text(copy.objectRecallReveal));
      await _tap(tester, find.bySemanticsLabel('Đèn lồng có dấu chữ V'));
      await _tap(tester, find.bySemanticsLabel('Thuyền có ba chấm'));
      await _tap(tester, find.text(copy.objectRecallCheck));
      expect(find.text(copy.objectRecallHits(1, 2)), findsOneWidget);
      expect(
        find.bySemanticsLabel('Đèn lồng có hai vạch · đã xuất hiện'),
        findsOneWidget,
      );
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeObjectRecall(), isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'normal play keeps a hidden round and selected objects across screen reopen',
    (tester) async {
      const locale = Locale('en');
      final copy = lookupAppLocalizations(locale);
      await _open(tester, store, locale);
      await _tap(tester, find.text(copy.start));
      final question = ObjectRecallDeck(
        seed: 61,
        tier: ObjectRecallTier.starter,
      ).puzzles.first;
      final target = question.targets.first;
      final label = copy.objectRecallDescription(
        copy.objectRecallFamily(target.family.name),
        copy.objectRecallMark(target.mark.name),
      );
      expect(find.bySemanticsLabel(label), findsOneWidget);
      await pressOnly(tester, find.text(copy.objectRecallHide));
      final hidden = (await store.activeObjectRecall())!;
      expect(hidden.replay().phase, ObjectRecallPhase.delay);
      await tester.pumpWidget(const SizedBox.shrink());
      await _open(tester, store, locale);
      await pressOnly(tester, find.text(copy.resume));
      expect(find.bySemanticsLabel(label), findsNothing);
      expect(
        tester.widget<FilledButton>(_button(copy.objectRecallReveal)).onPressed,
        isNull,
      );
      await tester.pump(const Duration(seconds: 1));
      await _tap(tester, find.text(copy.objectRecallReveal));
      await _tap(tester, find.bySemanticsLabel(label));
      final selected = (await store.activeObjectRecall())!;
      expect(selected.replay().selected, hasLength(1));
      await tester.pumpWidget(const SizedBox.shrink());
      await _open(tester, store, locale);
      await _tap(tester, find.text(copy.resume));
      expect(find.text(copy.objectRecallSelection(1, 3)), findsOneWidget);
      expect((await store.activeObjectRecall())!.toRow(), selected.toRow());
      final archive = ProgressBackup.decode(
        (await store.exportProgress()).encode(),
      );
      expect(archive.version, 18);
      expect(archive.objectRecallSessions!.single.toRow(), selected.toRow());
      expect(tester.takeException(), isNull);
    },
  );
}

Finder _button(String label) => find.widgetWithText(FilledButton, label);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _open(
  WidgetTester tester,
  MemorySqlStore store,
  Locale locale,
) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ObjectRecallScreen(initialSeed: 61, store: store),
    ),
  );
  await tester.pumpAndSettle();
}
