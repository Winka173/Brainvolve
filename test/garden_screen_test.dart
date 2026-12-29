import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/features/garden/garden_layout.dart';
import 'package:cognivia/features/garden/garden_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Mind Garden previews, places a fern, rejects an overlap and undoes after reopening',
    (tester) async {
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      await tester.binding.setSurfaceSize(const Size(700, 1300));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await _open(tester, store);
      await _press(tester, find.text('Fern · 2 available'));
      final topLeft = find.byKey(const ValueKey('garden-plot-0'));
      await _press(tester, topLeft);
      expect((await store.openGarden()).layout.placements, isEmpty);
      await _press(tester, find.text('Place here'));
      expect(
        (await store.openGarden()).layout.at((row: 0, column: 0))?.decor,
        GardenDecor.fern,
      );
      await _press(tester, find.text('Stones · 3 available'));
      await _press(tester, topLeft);
      expect(
        find.text('Another item uses this space. Choose another plot.'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, 'Place here'),
            )
            .onPressed,
        isNull,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await _open(tester, store);
      await _press(tester, find.text('Undo last edit'));
      expect((await store.openGarden()).layout.placements, isEmpty);
    },
  );

  testWidgets(
    'on a small phone picking a plant brings its controls into view',
    (tester) async {
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await _open(tester, store);
      await tester.tap(find.text('Fern · 2 available'));
      await tester.pumpAndSettle();
      final place = find.widgetWithText(FilledButton, 'Place here');
      expect(place.hitTestable(), findsOneWidget);
      // The garden stays above them, to choose a plot from.
      expect(
        find.byKey(const ValueKey('garden-plot-13')).hitTestable(),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Vietnamese at 200 percent exposes labeled plots without overflow',
    (tester) async {
      final store = MemorySqlStore(NativeDatabase.memory());
      addTearDown(store.close);
      await tester.binding.setSurfaceSize(const Size(320, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      const locale = Locale('vi');
      final copy = lookupAppLocalizations(locale);
      await _open(tester, store, locale: locale);
      await _press(
        tester,
        find.text(copy.gardenInventoryCount(copy.gardenFern, 2)),
      );
      final plot = find.byKey(const ValueKey('garden-plot-0'));
      await tester.scrollUntilVisible(
        plot,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await _press(tester, plot);
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> _open(
  WidgetTester tester,
  MemorySqlStore store, {
  Locale locale = const Locale('en'),
}) async {
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: GardenScreen(store: store),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _press(WidgetTester tester, Finder control) async {
  if (control.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      control,
      180,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(control);
  await tester.pump();
  await tester.tap(control);
  await tester.pumpAndSettle();
}
