// SHOTS_DIR=<dir> [LOCALE=xx] flutter test --no-pub tool/pc_welcome_test.dart
import 'package:cognivia/core/design/cognivia_theme.dart';
import 'package:cognivia/features/welcome/film_times.dart';
import 'package:cognivia/features/welcome/welcome_film.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'pc_welcome.dart';
import 'play_films_test.dart' show loadFonts;

void main() {
  setUpAll(loadFonts);
  pcWelcome(
    pages: FilmTimes.chapters,
    (t, locale) => t.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        locale: Locale(locale),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: cogniviaTheme(Brightness.light),
        home: WelcomeFilm(onDone: () {}),
      ),
    ),
    // The film goes on by itself: each chapter is looked at in its still.
    show: (t, page) {
      final film = t.state<WelcomeFilmState>(find.byType(WelcomeFilm));
      film.clock.value = FilmTimes.stills[page] / FilmTimes.total;
    },
  );
}
