import 'package:cognivia/core/design/cognivia_theme.dart';
import 'package:cognivia/features/welcome/film_times.dart';
import 'package:cognivia/features/welcome/welcome_film.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/play_films_test.dart' show loadFonts;

/// The first run in a PC window: nothing overflows, the words grow with the
/// window, the chapters turn from the keyboard.
void main() {
  setUpAll(loadFonts);
  const next = ValueKey('welcome-next');

  Future<void> windows(
    WidgetTester t,
    Size size,
    String locale,
    Future<void> Function(WelcomeFilmState film) body, [
    VoidCallback? done,
  ]) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    t.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    try {
      await t.pumpWidget(
        MaterialApp(
          locale: Locale(locale),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: cogniviaTheme(Brightness.light),
          home: WelcomeFilm(onDone: done ?? () {}),
        ),
      );
      await t.pump();
      await body(t.state(find.byType(WelcomeFilm)));
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 1));
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  }

  for (final size in const [
    Size(720, 480),
    Size(800, 600),
    Size(1280, 720),
    Size(1920, 1080),
    Size(520, 720),
  ]) {
    for (final locale in const ['en', 'de', 'ar']) {
      testWidgets('fits ${size.width} $locale', (t) async {
        await windows(t, size, locale, (film) async {
          for (var i = 0; i < FilmTimes.chapters; i++) {
            film.clock.value = FilmTimes.stills[i] / FilmTimes.total;
            await t.pump();
            await t.pump(const Duration(milliseconds: 600));
            expect(t.takeException(), isNull, reason: 'chapter $i');
            expect(find.byKey(next).hitTestable(), findsOneWidget);
          }
          if (size.width == 1920) {
            expect(t.getSize(find.byKey(next)).width, greaterThan(600));
          }
        });
      });
    }
  }

  testWidgets('turns and leaves from the keyboard', (t) async {
    var left = 0;
    await windows(t, const Size(1280, 720), 'en', (film) async {
      int chapter() => FilmTimes.chapterAt(film.clock.value * FilmTimes.total);
      Future<void> press(LogicalKeyboardKey key) async {
        await t.sendKeyEvent(key);
        await t.pump();
        await t.pump(const Duration(milliseconds: 300));
      }

      await press(LogicalKeyboardKey.space);
      expect(chapter(), 1);
      await press(LogicalKeyboardKey.pageDown);
      expect(chapter(), 2);
      await press(LogicalKeyboardKey.pageUp);
      expect(chapter(), 1);
      await press(LogicalKeyboardKey.escape);
      expect(left, 1);
    }, () => left++);
  });
}
