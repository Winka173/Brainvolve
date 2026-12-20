import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'feedback_audio_native.dart'
    if (dart.library.js_interop) 'feedback_audio_web.dart';
import '../../games/framework/game_definition.dart';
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

  /// Drum Beat's drum hit or beat click, when feedback sounds are on.
  static void drum(BuildContext context, {required bool hit}) {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if ((lifecycle == null || lifecycle == AppLifecycleState.resumed) &&
        context.getInheritedWidgetOfExactType<FeedbackAudio>()?.enabled ==
            true) {
      unawaited(_play(hit ? 'drum_hit' : 'drum_click'));
    }
  }

  /// Listener for graded answers (the board effects layer of the custom
  /// game screens). Called whether or not sound is on.
  static void Function(bool correct)? onOutcome;

  static void outcome(BuildContext context, {required bool correct}) {
    onOutcome?.call(correct);
    play(context, correct ? FeedbackCue.correct : FeedbackCue.review);
  }

  static void silenceEnabledGame(BuildContext context) {
    if (context.getInheritedWidgetOfExactType<FeedbackAudio>()?.enabled ==
        true) {
      unawaited(stop());
    }
  }

  /// A right answer plays its skill's sound, a miss the shared one, when
  /// the player has sound effects on.
  static void answer(
    BuildContext context,
    SkillAxis skill, {
    required bool correct,
    int combo = 1,
  }) {
    final audio = context.getInheritedWidgetOfExactType<FeedbackAudio>();
    if (audio == null || !audio.enabled) return;
    final name = correct
        ? 'skill_${skill == SkillAxis.problemSolving ? 'problem_solving' : skill.name}'
        : 'miss';
    unawaited(_playAt(name, answerRate(correct: correct, combo: combo)));
  }

  static final _jitter = math.Random();

  /// Playback rate for an answer sound: each right answer in a row rises a
  /// semitone (up to seven), and every sound varies by up to ±3% so repeats
  /// never sound mechanical.
  static double answerRate({
    required bool correct,
    required int combo,
    math.Random? random,
  }) {
    final steps = correct ? (combo - 1).clamp(0, 7) : 0;
    final jitter = 1 + ((random ?? _jitter).nextDouble() * .06 - .03);
    return math.pow(2, steps / 12).toDouble() * jitter;
  }

  static Future<bool> _playAt(String name, double rate) async {
    try {
      return await playPlatformClipAt(name, rate);
    } on Object {
      return false;
    }
  }

  /// Android rich haptic composition; false where unsupported.
  static Future<bool> richHaptic() async {
    try {
      return await platformHaptic('rich');
    } on Object {
      return false;
    }
  }

  /// Android action haptics; returns false where unsupported.
  static Future<bool> haptic(String kind) async {
    try {
      return await platformHaptic(kind);
    } on Object {
      return false;
    }
  }

  static final _memoryClip = RegExp(r'^memory_(?:soft|bell|reed)_[1-5]$');

  static Future<bool> preview(FeedbackCue cue) => _play(cue.name);

  /// Playback initiated by an explicit choice to use the audible game mode.
  static Future<bool> playMemoryTone(String name) async =>
      _memoryClip.hasMatch(name) && await _play(name);

  static Future<bool> _play(String name) async {
    try {
      return await playPlatformClip(name);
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
