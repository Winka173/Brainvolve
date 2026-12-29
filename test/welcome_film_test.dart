import 'package:cognivia/core/design/cognivia_theme.dart';
import 'package:cognivia/features/training/daily_training.dart';
import 'package:cognivia/features/welcome/film_painter.dart';
import 'package:cognivia/features/welcome/film_times.dart';
import 'package:cognivia/features/welcome/welcome_film.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _next = ValueKey('welcome-next');
const _skip = ValueKey('welcome-skip');

Widget _app(
  Widget home, {
  Locale locale = const Locale('en'),
  bool still = false,
  bool spoken = false,
  double text = 1,
}) => MaterialApp(
  locale: locale,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  theme: cogniviaTheme(Brightness.light),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(
      disableAnimations: still,
      accessibleNavigation: spoken,
      textScaler: TextScaler.linear(text),
    ),
    child: child!,
  ),
  home: home,
);

/// Reads the pictures for real, then lets the film start.
Future<WelcomeFilmState> _start(WidgetTester tester, Widget app) async {
  await tester.pumpWidget(app);
  await tester.runAsync(() async {
    for (var i = 0; i < 100; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
  });
  await tester.pump();
  return tester.state(find.byType(WelcomeFilm));
}

double _ms(WelcomeFilmState film) => film.clock.value * FilmTimes.total;

/// Text that is up, without the copies that only hold the height.
Finder _words(String text) => find.descendant(
  of: find.byType(AnimatedSwitcher),
  matching: find.text(text),
);

void main() {
  test('chapters, stills and boards are in order', () {
    for (var i = 0; i < FilmTimes.chapters; i++) {
      expect(FilmTimes.chapterAt(FilmTimes.stills[i]), i);
      expect(FilmTimes.chapterAt(FilmTimes.endOf(i)), i);
    }
    for (var i = 0; i < 3; i++) {
      expect(FilmTimes.boardIn[i], lessThan(FilmTimes.verdicts[i]));
      expect(FilmTimes.verdicts[i], lessThan(FilmTimes.boardOut[i]));
    }
  });

  test('the block never jumps and ends in its place in the head', () {
    var last = blockAt(0).at;
    for (var t = 8.0; t <= FilmTimes.total; t += 8) {
      final at = blockAt(t).at;
      expect((at - last).distance, lessThan(18), reason: 'at $t');
      last = at;
    }
    expect((last - headCell(headLast, 2)).distance, lessThan(.01));
  });

  test('the day shows as many games as a daily plan has', () {
    expect(filmDay, hasLength(DailyTrainingPlan.activityCount));
    for (final game in filmDay) {
      expect(DailyTrainingPlan.availableGames, contains(game));
    }
  });

  testWidgets('no counts, no Premium, in any language', (tester) async {
    for (final locale in AppLocalizations.supportedLocales) {
      final copy = await AppLocalizations.delegate.load(locale);
      for (final text in [
        copy.welcomeMeetText,
        copy.welcomeChooseTitle,
        copy.welcomeChooseText,
        copy.dailyTitle,
        copy.welcomeDayText,
        copy.welcomeClimbTitle,
        copy.welcomeClimbText,
        copy.welcomeModesTitle,
        copy.welcomeModesText,
        copy.gardenTitle,
        copy.welcomeGardenText,
        copy.welcomeGrowText,
      ]) {
        expect(text.toLowerCase(), isNot(contains('premium')));
        expect(RegExp(r'\d{2,}').hasMatch(text), isFalse, reason: text);
      }
    }
  });

  testWidgets('every picture is in the bundle', (tester) async {
    await tester.runAsync(() async {
      for (final art in filmArt) {
        expect((await rootBundle.load(art)).lengthInBytes, greaterThan(0));
      }
    });
  });

  testWidgets('plays to its end by itself and only the button leaves', (
    tester,
  ) async {
    var done = 0;
    final film = await _start(tester, _app(WelcomeFilm(onDone: () => done++)));
    expect(_words('Meet Brainvolve'), findsOneWidget);
    for (var i = 0; i < FilmTimes.total / 100 + 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(_ms(film), FilmTimes.total);
    expect(done, 0);
    expect(tester.hasRunningAnimations, isFalse);
    await tester.tap(find.text("Let's play"));
    await tester.tap(find.text("Let's play"));
    expect(done, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Next runs ahead, back returns, pause holds, Skip leaves', (
    tester,
  ) async {
    var done = 0;
    final film = await _start(tester, _app(WelcomeFilm(onDone: () => done++)));
    await tester.tap(find.byKey(_next));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(FilmTimes.chapterAt(_ms(film)), 1);
    await tester.tap(find.byTooltip('Pause'));
    await tester.pump();
    final held = _ms(film);
    await tester.pump(const Duration(seconds: 2));
    expect(_ms(film), held);
    await tester.tap(find.byTooltip('Resume'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(_ms(film), greaterThan(held));
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(FilmTimes.chapterAt(_ms(film)), 0);
    expect(done, 0);
    await tester.tap(find.byKey(_skip));
    expect(done, 1);
  });

  testWidgets('keyboard: arrows move, Escape leaves', (tester) async {
    var done = 0;
    final film = await _start(tester, _app(WelcomeFilm(onDone: () => done++)));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 20));
    expect(FilmTimes.chapterAt(_ms(film)), 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pump();
    expect(FilmTimes.chapterAt(_ms(film)), 0);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    expect(done, 1);
  });

  testWidgets('reduced motion shows finished pictures and never moves', (
    tester,
  ) async {
    var done = 0;
    final film = await _start(
      tester,
      _app(WelcomeFilm(onDone: () => done++), still: true),
    );
    for (var i = 0; i < FilmTimes.chapters; i++) {
      await tester.pump(const Duration(seconds: 1));
      expect(_ms(film), closeTo(FilmTimes.stills[i], .01));
      expect(tester.hasRunningAnimations, isFalse);
      await tester.tap(find.byKey(_next));
      await tester.pump();
    }
    expect(done, 1);
  });

  testWidgets('with a screen reader it waits after each chapter', (
    tester,
  ) async {
    final film = await _start(
      tester,
      _app(WelcomeFilm(onDone: () {}), spoken: true),
    );
    await tester.pump(const Duration(seconds: 9));
    await tester.pump(const Duration(seconds: 1));
    expect(_ms(film), closeTo(FilmTimes.endOf(0), .5));
    // The only chapter in the tree is the one that is up.
    expect(find.bySemanticsLabel(RegExp('Meet Brainvolve')), findsWidgets);
    expect(find.bySemanticsLabel(RegExp('Every game counts')), findsNothing);
    await tester.tap(find.byKey(_next));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(seconds: 1));
    expect(FilmTimes.chapterAt(_ms(film)), 1);
  });

  testWidgets('fits every language, small and large windows, large text', (
    tester,
  ) async {
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;
    for (final (size, text) in const [
      (Size(320, 568), 1.0),
      (Size(360, 760), 2.0),
      (Size(780, 360), 1.3),
      (Size(1280, 800), 1.0),
    ]) {
      tester.view.physicalSize = size;
      for (final locale in AppLocalizations.supportedLocales) {
        await tester.pumpWidget(
          _app(
            WelcomeFilm(key: UniqueKey(), onDone: () {}),
            locale: locale,
            still: true,
            text: text,
          ),
        );
        for (var i = 0; i < FilmTimes.chapters - 1; i++) {
          await tester.tap(find.byKey(_next));
          await tester.pump(const Duration(milliseconds: 200));
        }
        expect(tester.takeException(), isNull, reason: '$locale $size $text');
      }
    }
  });

  testWidgets('the gate shows the film once, then the app', (tester) async {
    var saved = 0;
    await _start(
      tester,
      _app(
        WelcomeGate(
          load: () async => null,
          save: () async => saved++,
          child: const Text('home'),
        ),
      ),
    );
    expect(find.text('home'), findsNothing);
    await tester.tap(find.byKey(_skip));
    // Home is laid out behind the film first, then the block opens on it.
    await tester.pump();
    expect(find.text('home'), findsOneWidget);
    expect(find.byType(WelcomeFilm), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 360));
    expect(find.byType(WelcomeFilm), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(find.text('home'), findsOneWidget);
    expect(find.byType(WelcomeFilm), findsNothing);
    expect(saved, 1);
  });

  testWidgets('seen, unreadable or not asked for: the app opens', (
    tester,
  ) async {
    for (final load in <Future<bool?> Function()?>[
      () async => true,
      () async => throw StateError('no storage'),
      null,
    ]) {
      await tester.pumpWidget(
        _app(
          WelcomeGate(key: UniqueKey(), load: load, child: const Text('home')),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('home'), findsOneWidget);
      expect(find.byType(WelcomeFilm), findsNothing);
    }
  });
}
