import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:in_app_review/in_app_review.dart';

/// Asks for a store rating only at a happy moment (a personal best or a
/// streak milestone), after at least three finished sessions on two days or
/// more, and at most once every 120 days, with no question of our own before
/// it. The store decides whether the dialog actually shows. On Windows it is
/// the Microsoft Store's rating dialog.
abstract final class ReviewPrompt {
  static Future<String?> Function(String key)? loadText;
  static Future<void> Function(String key, String value)? saveText;
  static const _gap = Duration(days: 120);
  static const _offline = Duration(days: 7);
  static const minSessions = 3;
  static const minAge = Duration(days: 2);
  static const _store = MethodChannel('cognivia/store');
  static var _busy = false;

  static Future<void> happyMoment({
    required int finishedSessions,
    DateTime? now,
  }) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS &&
            defaultTargetPlatform != TargetPlatform.windows) ||
        finishedSessions < minSessions) {
      return;
    }
    final load = loadText, save = saveText;
    if (load == null || save == null || _busy) return;
    _busy = true;
    final at = now ?? DateTime.now();
    try {
      final first = int.tryParse(await load('review_first') ?? '');
      if (first == null) {
        await save('review_first', '${at.millisecondsSinceEpoch}');
        return;
      }
      if (at.difference(DateTime.fromMillisecondsSinceEpoch(first)) < minAge) {
        return;
      }
      final last = int.tryParse(await load('review_asked') ?? '');
      if (last != null &&
          at.difference(DateTime.fromMillisecondsSinceEpoch(last)) < _gap) {
        return;
      }
      if (defaultTargetPlatform == TargetPlatform.windows) {
        await save('review_asked', '${at.millisecondsSinceEpoch}');
        if (await _store.invokeMethod<String>('review') == 'offline') {
          final soon = at.subtract(_gap - _offline);
          await save('review_asked', '${soon.millisecondsSinceEpoch}');
        }
        return;
      }
      final review = InAppReview.instance;
      if (!await review.isAvailable()) return;
      await save('review_asked', '${at.millisecondsSinceEpoch}');
      await review.requestReview();
    } on Object {
      // A rating prompt is never worth an error.
    } finally {
      _busy = false;
    }
  }
}
