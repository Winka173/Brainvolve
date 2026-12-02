import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/attention/selective_attention_screen.dart';
import 'package:cognivia/games/memory/memory_matrix_grid.dart';
import 'package:cognivia/games/memory/memory_matrix_rules.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Vietnamese at 200% distinguishes an exact match from shape and texture lures',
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
          home: SelectiveAttentionScreen(initialSeed: 61, store: store),
        ),
      );
      await tester.pumpAndSettle();
      await _tap(tester, find.text(copy.tutorial));
      final triangle = matrixShapeName(copy, MatrixShape.triangle);
      final stripes = matrixTextureName(copy, MatrixTexture.stripes);
      final outline = matrixTextureName(copy, MatrixTexture.outline);
      expect(
        find.bySemanticsLabel(
          copy.selectiveAttentionDescription(
            copy.selectiveAttentionTarget,
            triangle,
            stripes,
          ),
        ),
        findsOneWidget,
      );
      await _tap(tester, find.text(copy.selectiveAttentionShow));
      await tester.sendKeyEvent(LogicalKeyboardKey.keyR);
      await tester.pumpAndSettle();
      expect(find.text(copy.selectiveAttentionHit), findsOneWidget);
      await _tap(tester, find.text(copy.sequenceNextRound));
      await _tap(tester, find.text(copy.selectiveAttentionShow));
      expect(
        find.bySemanticsLabel(
          copy.selectiveAttentionDescription(
            copy.selectiveAttentionCue,
            triangle,
            outline,
          ),
        ),
        findsOneWidget,
      );
      await _tap(tester, find.text(copy.selectiveAttentionRespond));
      expect(find.text(copy.selectiveAttentionFalseAlarm), findsOneWidget);
      await _tap(tester, find.text(copy.sequenceNextRound));
      await _tap(tester, find.text(copy.selectiveAttentionShow));
      await tester.sendKeyEvent(LogicalKeyboardKey.keyS);
      await tester.pumpAndSettle();
      expect(find.text(copy.selectiveAttentionWithheld), findsOneWidget);
      await _tap(tester, find.text(copy.sequenceNextRound));
      await _tap(tester, find.text(copy.selectiveAttentionShow));
      await _tap(tester, find.text(copy.selectiveAttentionPass));
      expect(find.text(copy.selectiveAttentionMiss), findsOneWidget);
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeSelectiveAttention(), isNull);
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
