// Exports the catalog for the static site: flutter test tools/store/site_data_test.dart
import 'dart:convert';
import 'dart:io';

import 'package:cognivia/core/design/game_thumbnail.dart';
import 'package:cognivia/games/framework/game_definition.dart';
import 'package:cognivia/l10n/game_copy.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('export catalog', () {
    final en = lookupAppLocalizations(const Locale('en'));
    final vi = lookupAppLocalizations(const Locale('vi'));
    final games = [
      for (final g in GameDefinition.values)
        {
          'id': g.id,
          'name': g.name,
          'art': GameThumbnail.artPath(g),
          'access': g.access.name,
          'skill': g.primary.name,
          'title': {'en': g.title(en), 'vi': g.title(vi)},
          'skillLabel': {'en': g.primary.label(en), 'vi': g.primary.label(vi)},
        },
    ];
    File('build/site.json').writeAsStringSync(jsonEncode(games));
    expect(games, hasLength(155));
  });
}
