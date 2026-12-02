import 'dart:async';

import 'package:flutter/widgets.dart';

import 'feedback_audio_native.dart'
    if (dart.library.js_interop) 'feedback_audio_web.dart';
import 'feedback_cue.dart';

class FeedbackAudio extends InheritedWidget {
  const FeedbackAudio({super.key, required this.enabled, required super.child});

  final bool enabled;

  static void play(BuildContext context, FeedbackCue cue) {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if ((lifecycle == null || lifecycle == AppLifecycleState.resumed) &&
        context.getInheritedWidgetOfExactType<FeedbackAudio>()?.enabled ==
            true) {
      unawaited(preview(cue));
    }
  }

  static void outcome(BuildContext context, {required bool correct}) =>
      play(context, correct ? FeedbackCue.correct : FeedbackCue.review);

  static void silenceEnabledGame(BuildContext context) {
    if (context.getInheritedWidgetOfExactType<FeedbackAudio>()?.enabled ==
        true) {
      unawaited(stop());
    }
  }

  static Future<bool> preview(FeedbackCue cue) async {
    try {
      return await playPlatformCue(cue);
    } on Object {
      return false;
    }
  }

  static Future<void> stop() async {
    try {
      await stopPlatformCue();
    } on Object {
      // Audio availability must not interrupt gameplay.
    }
  }

  @override
  bool updateShouldNotify(FeedbackAudio oldWidget) =>
      enabled != oldWidget.enabled;
}
