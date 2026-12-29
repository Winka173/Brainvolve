import 'package:cognivia/core/audio/ambient_music.dart';
import 'package:cognivia/core/design/when_seen.dart';
import 'package:cognivia/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void _go(WidgetTester tester, List<AppLifecycleState> states) {
  for (final state in states) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
}

const _hide = [
  AppLifecycleState.inactive,
  AppLifecycleState.hidden,
  AppLifecycleState.paused,
];
const _show = [
  AppLifecycleState.hidden,
  AppLifecycleState.inactive,
  AppLifecycleState.resumed,
];

void main() {
  testWidgets('hiding the app stops the art at once, without a frame', (
    tester,
  ) async {
    _go(tester, [AppLifecycleState.resumed]);
    final calls = <bool>[];
    await tester.pumpWidget(
      WhenSeen(onChanged: calls.add, child: const SizedBox.square()),
    );
    expect(calls, isEmpty);
    _go(tester, _hide);
    expect(calls, [false]);
    _go(tester, _show);
    expect(calls, [false, true]);
  });

  testWidgets('art scrolled off the page stops and comes back', (tester) async {
    _go(tester, [AppLifecycleState.resumed]);
    final calls = <bool>[];
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: SingleChildScrollView(
          controller: scroll,
          child: Column(
            children: [
              WhenSeen(
                onChanged: calls.add,
                child: const SizedBox(height: 50, width: 50),
              ),
              const SizedBox(height: 3000),
            ],
          ),
        ),
      ),
    );
    scroll.jumpTo(30);
    await tester.pumpAndSettle();
    expect(calls, isEmpty);
    scroll.jumpTo(900);
    await tester.pumpAndSettle();
    expect(calls, [false]);
    // Off the page it stays still when the app comes back.
    _go(tester, [..._hide, ..._show]);
    await tester.pumpAndSettle();
    expect(calls, [false]);
    scroll.jumpTo(0);
    await tester.pumpAndSettle();
    expect(calls, [false, true]);
  });

  testWidgets('Zen music pauses while the app is hidden', (tester) async {
    _go(tester, [AppLifecycleState.resumed]);
    final calls = <String>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.allMessagesHandler = (channel, handler, message) async {
      if (!channel.startsWith('xyz.luan/audioplayers')) {
        return handler?.call(message);
      }
      const codec = StandardMethodCodec();
      calls.add(codec.decodeMethodCall(message).method);
      return codec.encodeSuccessEnvelope(null);
    };
    addTearDown(() => messenger.allMessagesHandler = null);
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: AmbientMusicSwitch()),
      ),
    );
    await tester.runAsync(() async {
      await tester.tap(find.byType(Switch));
      await Future<void>.delayed(const Duration(milliseconds: 300));
      calls.clear();
      _go(tester, _hide);
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    expect(calls, contains('pause'));
    _go(tester, _show);
  });
}
