import 'package:cognivia/core/design/mascot.dart';
import 'package:cognivia/core/design/rive_art.dart';
import 'package:cognivia/features/settings/credits_screen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

void main() {
  test('an animation file is read once, however many pages show it', () async {
    final read = <String>[];
    var fail = false;
    final files = RiveFiles<List<String>>((asset) => [asset], (loader) async {
      read.add(loader.single);
      if (fail) throw StateError('unreadable');
    });
    expect(files.of('a.riv'), same(files.of('a.riv')));
    await pumpEventQueue();
    expect(files.of('a.riv'), ['a.riv']);
    files.of('b.riv');
    expect(read, ['a.riv', 'b.riv']);

    fail = true;
    final broken = files.of('c.riv');
    await pumpEventQueue();
    expect(files.of('c.riv'), isNot(same(broken)));
  });

  testWidgets('Rive art shows its fallback while the runtime is off', (
    tester,
  ) async {
    expect(riveReady.value, isFalse);
    await tester.pumpWidget(
      _app(
        const RiveArt(
          asset: 'assets/rive/gummo.riv',
          fallback: Text('fallback'),
        ),
      ),
    );
    expect(find.text('fallback'), findsOneWidget);
    await tester.pumpWidget(_app(const Mascot(interactive: true)));
    await tester.pumpAndSettle();
    expect(find.byType(CustomPaint), findsWidgets);
  });

  testWidgets('credits name every CC BY animation with its author', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 3000));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(_app(const CreditsScreen()));
    for (final author in ['charmotion', 'margaritas']) {
      expect(find.textContaining(author), findsOneWidget, reason: author);
    }
    expect(find.textContaining('CC BY 4.0'), findsWidgets);
  });
}
