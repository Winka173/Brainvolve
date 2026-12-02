import 'package:cognivia/core/storage/memory_sql_store.dart';
import 'package:cognivia/games/memory/sound_memory_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late MemorySqlStore store;
  setUp(() => store = MemorySqlStore(NativeDatabase.memory()));
  tearDown(() => store.close());

  testWidgets(
    'visual practice plays without requesting audio at 200% Vietnamese text',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 790));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final audio = <String>[];
      const locale = Locale('vi');
      final copy = lookupAppLocalizations(locale);
      await _open(tester, store, locale, (name) async {
        audio.add(name);
        return true;
      }, () async {});
      await _tap(tester, find.text(copy.tutorial));
      for (final level in [1, 5, 1]) {
        expect(
          find.bySemanticsLabel(copy.soundMemoryPitch(level)),
          findsOneWidget,
        );
        await tester.pump(const Duration(milliseconds: 1350));
        await tester.pumpAndSettle();
      }
      for (final level in [1, 5, 1]) {
        await _tap(tester, find.text(copy.soundMemoryPitch(level)));
      }
      await _tap(tester, find.text(copy.soundMemoryCheck));
      expect(find.text(copy.soundMemoryGrade(3, 3)), findsOneWidget);
      expect(audio, isEmpty);
      await _tap(tester, find.text(copy.practiceDone));
      expect(await store.activeSoundMemory(), isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'unavailable audio preserves the same audible cue and pause stops playback',
    (tester) async {
      final requested = <String>[];
      var available = false;
      var stopped = 0;
      const locale = Locale('en');
      final copy = lookupAppLocalizations(locale);
      await _open(
        tester,
        store,
        locale,
        (name) async {
          requested.add(name);
          return available;
        },
        () async {
          stopped++;
        },
      );
      await _tap(tester, find.text(copy.soundMemoryAudio));
      await _tap(tester, find.text(copy.tutorial));
      expect(find.text(copy.soundMemoryUnavailable), findsOneWidget);
      expect(requested, ['memory_soft_1']);
      expect(find.bySemanticsLabel(copy.soundMemoryPitch(1)), findsNothing);
      await tester.pump(const Duration(seconds: 5));
      expect(requested, ['memory_soft_1']);
      available = true;
      await _tap(tester, find.text(copy.soundMemoryRetry));
      expect(requested, ['memory_soft_1', 'memory_soft_1']);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 3));
      expect(stopped, greaterThan(0));
      expect(requested, hasLength(2));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await _tap(tester, find.text(copy.resume));
      expect(requested, ['memory_soft_1', 'memory_soft_1', 'memory_soft_1']);
      expect(find.bySemanticsLabel(copy.soundMemoryPitch(1)), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}

Future<void> _tap(WidgetTester tester, Finder button) async {
  await tester.ensureVisible(button);
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> _open(
  WidgetTester tester,
  MemorySqlStore store,
  Locale locale,
  Future<bool> Function(String) play,
  Future<void> Function() stop,
) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pumpWidget(
    MaterialApp(
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: SoundMemoryScreen(
        initialSeed: 61,
        store: store,
        playTone: play,
        stopTone: stop,
      ),
    ),
  );
  await tester.pumpAndSettle();
}
