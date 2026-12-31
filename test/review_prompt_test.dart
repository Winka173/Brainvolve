import 'package:cognivia/core/platform/review_prompt.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('asks after three sessions and two days, once in 120 days', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    final kept = <String, String>{};
    ReviewPrompt.loadText = (key) async => kept[key];
    ReviewPrompt.saveText = (key, value) async => kept[key] = value;
    addTearDown(() {
      debugDefaultTargetPlatformOverride = null;
      ReviewPrompt.loadText = null;
      ReviewPrompt.saveText = null;
    });
    var asked = 0;
    var answer = 'offline';
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('cognivia/store'), (
          call,
        ) async {
          expect(call.method, 'review');
          asked++;
          return answer;
        });
    final first = DateTime(2027);
    Future<void> on(int day, {int sessions = 3}) => ReviewPrompt.happyMoment(
      finishedSessions: sessions,
      now: first.add(Duration(days: day)),
    );
    await on(0);
    await on(1);
    await on(2, sessions: 2);
    expect(asked, 0);
    await on(2);
    expect(asked, 1);
    // The Store was out of reach: a week later, not sooner.
    await on(8);
    expect(asked, 1);
    answer = 'canceled';
    await on(9);
    expect(asked, 2);
    await on(100);
    expect(asked, 2);
    await on(129);
    expect(asked, 3);
  });
}
