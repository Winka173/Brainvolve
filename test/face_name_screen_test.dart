import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/memory/face_name_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:cognivia/games/framework/play/play.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/recall_games.dart';

void main() {
  testWidgets(
    'large Vietnamese practice differentiates fictional portraits without their colors',
    (tester) async {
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
          home: FaceNameScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      const withScarf = 'Chân dung tóc xoăn, quàng khăn';
      const withGlasses = 'Chân dung tóc xoăn, đeo kính tròn';
      expect(find.bySemanticsLabel('$withGlasses. Tên An'), findsOneWidget);
      expect(find.bySemanticsLabel('$withScarf. Tên Bảo'), findsOneWidget);
      await pressOnly(tester, find.text(copy.faceNameHide));
      expect(find.bySemanticsLabel('$withScarf. Tên Bảo'), findsNothing);
      final reveal = find.widgetWithText(FilledButton, copy.faceNameBegin);
      expect(tester.widget<FilledButton>(reveal).onPressed, isNull);
      await tester.pump(const Duration(seconds: 1));
      await _tap(tester, reveal);
      expect(find.bySemanticsLabel(withScarf), findsOneWidget);
      await _tap(tester, find.text('Bảo'));
      expect(find.bySemanticsLabel(withGlasses), findsOneWidget);
      expect(
        tester.widget<PlayPiece>(find.widgetWithText(PlayPiece, 'Bảo')).onTap,
        isNull,
      );
      await _tap(tester, find.text(copy.faceNameUndo));
      expect(find.bySemanticsLabel(withScarf), findsOneWidget);
      await _tap(tester, find.text('Bảo'));
      await _tap(tester, find.text('An'));
      await _tap(tester, find.text(copy.faceNameCheck));
      expect(find.text(copy.faceNameHits(2, 2)), findsOneWidget);
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeFaceName(), isNull);
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> _tap(WidgetTester tester, Finder control) async {
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}
