import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../choice_run.dart';
import '../game_definition.dart';
import '../session_storage_notice.dart';
import '../session_storage_state.dart';
import 'play_pages.dart';
import 'play_tone.dart';

/// What games that run their own stages share: the shell, the first page and
/// a run for the boards that expect one.

/// The frame's colours, the back gesture, and Esc or P to pause.
class PlayStages extends StatefulWidget {
  const PlayStages({
    super.key,
    required this.skill,
    required this.canPop,
    required this.onLeave,
    required this.onPause,
    required this.child,
  });

  final SkillAxis skill;
  final bool canPop;

  /// Asked for when [canPop] is false.
  final VoidCallback onLeave;

  /// Null while there is nothing to pause.
  final VoidCallback? onPause;
  final Widget child;

  @override
  State<PlayStages> createState() => _PlayStagesState();
}

class _PlayStagesState extends State<PlayStages> {
  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_key);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_key);
    super.dispose();
  }

  bool _key(KeyEvent event) {
    if (event is! KeyDownEvent ||
        widget.onPause == null ||
        ModalRoute.of(context)?.isCurrent == false ||
        event.logicalKey != LogicalKeyboardKey.keyP &&
            event.logicalKey != LogicalKeyboardKey.escape) {
      return false;
    }
    widget.onPause!();
    return true;
  }

  @override
  Widget build(BuildContext context) => PopScope<void>(
    canPop: widget.canPop,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) widget.onLeave();
    },
    child: PlayTheme(skill: widget.skill, child: widget.child),
  );
}

/// The page before a game: its rule, its choices and the ways to begin.
class PlaySetup extends StatelessWidget {
  const PlaySetup({
    super.key,
    required this.title,
    required this.rule,
    required this.locked,
    required this.onStart,
    required this.onTutorial,
    this.onLastResult,
    this.temporary = false,
    this.startLabel,
    this.tutorialLabel,
    this.notice,
    this.children = const [],
  });

  final String title, rule;

  /// Storage is busy or needs attention; Tutorial has its own say.
  final bool locked;
  final VoidCallback? onStart, onTutorial;
  final VoidCallback? onLastResult;

  /// Nothing can be saved, and the start button says so.
  final bool temporary;
  final String? startLabel, tutorialLabel;
  final Widget? notice;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    void back() => Navigator.maybePop(context);
    Text label(String text) => Text(text, textAlign: TextAlign.center);
    return PlayPage(
      title: title,
      onBack: back,
      aside: const PlayArt(),
      buttons: [
        FilledButton(
          onPressed: locked ? null : onStart,
          child: label(
            temporary ? copy.logicTemporary : startLabel ?? copy.start,
          ),
        ),
        if (onTutorial != null)
          OutlinedButton(
            onPressed: onTutorial,
            child: label(tutorialLabel ?? copy.tutorial),
          ),
        if (onLastResult != null)
          TextButton(
            onPressed: locked ? null : onLastResult,
            child: label(copy.lastResult),
          ),
      ],
      children: [?notice, PlayRule(rule), ...children],
    );
  }
}

/// Rules or notes over a board, to read and put away. A clock that runs on
/// the board goes on running.
Future<void> showPlayNotes(
  BuildContext context, {
  required String title,
  required List<String> lines,
}) {
  final tone = PlayTheme.of(context);
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: tone.ground,
    isScrollControlled: true,
    constraints: BoxConstraints(
      maxWidth: 620,
      maxHeight: MediaQuery.sizeOf(context).height * .86,
    ),
    builder: (sheet) => InheritedTheme.captureAll(
      context,
      SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Semantics(
                header: true,
                child: Text(
                  title,
                  style: playText(context, 24, display: true, color: tone.ink),
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 10,
                    children: [
                      for (final line in lines)
                        Text(
                          line,
                          style: playText(
                            context,
                            18,
                            color: tone.ink,
                            weight: FontWeight.w700,
                            height: 1.35,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              FilledButton(
                autofocus: true,
                onPressed: () => Navigator.pop(sheet),
                child: Text(MaterialLocalizations.of(context).closeButtonLabel),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Storage trouble as the frame and the pages show it, or null.
Widget? playNotice({
  required SessionSaveStatus? status,
  required VoidCallback reload,
  required VoidCallback? retry,
  String? retryLabel,
  bool busy = false,
}) => status == null
    ? null
    : Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: SessionStorageNotice(
          status: status,
          reload: reload,
          retry: retry,
          retryLabel: retryLabel,
          busy: busy,
        ),
      );

/// One board of a game whose run is not a [RoundRun], for the stages that
/// keep taps in order while the one before is saved.
class PlayTurn implements RoundRun {
  const PlayTurn({
    required this.round,
    this.roundCount = 1,
    this.reviewing = false,
    this.correct = false,
    this.can,
  });

  @override
  final int round, roundCount;
  @override
  final bool reviewing, correct;

  /// Whether an action counts now; any while the board is open if null.
  final bool Function(String action)? can;

  @override
  bool canApply(String action) => can?.call(action) ?? !reviewing;

  @override
  bool get complete => reviewing && round + 1 == roundCount;
  @override
  int get points => 0;
  @override
  bool apply(String action) => false;
}
