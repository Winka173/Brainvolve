import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';

/// Asks for a store rating only at a happy moment (a personal best or a
/// streak milestone), after at least ten finished sessions, and at most once
/// every 120 days. The store decides whether the dialog actually shows.
abstract final class ReviewPrompt {
  static Future<String?> Function(String key)? loadText;
  static Future<void> Function(String key, String value)? saveText;
  static const _gap = Duration(days: 120);
  static var _busy = false;

  static Future<void> happyMoment({
    required int finishedSessions,
    DateTime? now,
  }) async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS) ||
        finishedSessions < 10) {
      return;
    }
    final load = loadText, save = saveText;
    if (load == null || save == null || _busy) return;
    _busy = true;
    final at = now ?? DateTime.now();
    try {
      final last = int.tryParse(await load('review_asked') ?? '');
      if (last != null &&
          at.difference(DateTime.fromMillisecondsSinceEpoch(last)) < _gap) {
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
