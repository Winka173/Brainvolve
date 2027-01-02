import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/audio/feedback_audio.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/active_training_clock.dart';
import '../framework/game_definition.dart';
import '../framework/play/play.dart';
import '../framework/session_storage_state.dart';
import '../framework/tier_picker.dart';
import 'logic_grid_rules.dart';
import 'logic_session.dart';

class LogicGridScreen extends StatefulWidget {
  const LogicGridScreen({
    super.key,
    required this.initialSeed,
    required this.store,
    this.elapsedMilliseconds,
  });

  final int initialSeed;
  final LogicSessionStore store;
  final int Function()? elapsedMilliseconds;

  @override
  State<LogicGridScreen> createState() => _LogicGridScreenState();
}

class _LogicGridScreenState
    extends SessionStorageState<LogicGridScreen, LogicSessionConflict> {
  static const practiceSeed = 71;

  late int _seed = widget.initialSeed;
  late final AppLifecycleListener _lifecycle;
  late final _trainingTime = ActiveTrainingClock(
    elapsedMilliseconds: widget.elapsedMilliseconds,
  );
  LogicTier _tier = LogicTier.starter;
  LogicPuzzle? _puzzle;
  LogicPlacement? _checked;
  LogicScore? _score;
  List<int?> _houses = [];
  List<int?> _pets = [];
  bool _paused = false;
  bool _restored = false;
  bool _temporary = false;
  bool _practice = false;
  int _practiceStep = 0;
  bool _practiceMismatch = false;
  LogicSession? _session;
  LogicSession? _lastResult;
  bool _leaving = false;

  /// The place the next choice goes to.
  ({int row, bool house}) _slot = (row: 0, house: true);
  bool _showResult = false;

  bool get _complete => !_houses.contains(null) && !_pets.contains(null);
  bool get _teaching => _practice && _practiceStep < 2;
  bool get _inForeground =>
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        if (state != AppLifecycleState.resumed) unawaited(_pause());
      },
    );
    _load();
  }

  @override
  void startAtOnce() {
    if (_session != null) _resume();
  }

  @override
  void dispose() {
    _trainingTime.stop();
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _load() => storeSession(() async {
    final active = await widget.store.activeLogic();
    final latest = await widget.store.latestLogicResult();
    if (!mounted) return;
    setState(() {
      _lastResult = latest;
      _temporary = false;
      _practice = false;
      _restored = active != null;
      _paused = _restored;
      if (active == null) {
        _session = null;
        _puzzle = null;
        _trainingTime.restore(null);
      } else {
        _apply(active);
      }
    });
  }, opening: true);

  @override
  void onStorageUnavailable() {
    _session = null;
    _puzzle = null;
    _paused = false;
    _restored = false;
    _practice = false;
    _trainingTime.restore(null);
  }

  void _apply(LogicSession session) {
    if (_puzzle == null || _seed != session.seed || _tier != session.tier) {
      _puzzle = LogicPuzzle.generate(seed: session.seed, tier: session.tier);
      _slot = (row: 0, house: true);
    }
    _session = session;
    _trainingTime.restore(session.activeMs);
    _seed = session.seed;
    _tier = session.tier;
    _houses = session.houses;
    _pets = session.pets;
    _score = session.score;
    _checked = session.checked
        ? LogicPlacement(houses: _houses.cast<int>(), pets: _pets.cast<int>())
        : null;
    if (session.completedMs != null) _lastResult = session;
  }

  Future<void> _start({bool next = false}) async {
    final seed = next ? (_seed + 104729 - 1) % LogicPuzzle.maxSeed + 1 : _seed;
    if (!_temporary) {
      await storeSession(() async {
        final session = await widget.store.startLogic(
          seed: seed,
          tier: _tier,
          measureActiveTime: true,
        );
        if (!mounted) return;
        setState(() {
          _apply(session);
          _paused = !_inForeground;
          _restored = false;
        });
        _startClockAfterFrame();
      });
      return;
    }
    final puzzle = LogicPuzzle.generate(seed: seed, tier: _tier);
    setState(() {
      _session = null;
      _trainingTime.restore(null);
      _seed = seed;
      _puzzle = puzzle;
      _slot = (row: 0, house: true);
      _houses = List.filled(_tier.count, null);
      _pets = List.filled(_tier.count, null);
      _score = null;
      _checked = null;
      _paused = false;
    });
  }

  void _startPractice() {
    final puzzle = LogicPuzzle.generate(
      seed: practiceSeed,
      tier: LogicTier.starter,
    );
    setState(() {
      _practice = true;
      _practiceStep = 0;
      _slot = (row: puzzle.clues.first.left.index, house: true);
      _practiceMismatch = false;
      _session = null;
      _trainingTime.restore(null);
      _puzzle = puzzle;
      _houses = List.filled(puzzle.tier.count, null);
      _pets = List.filled(puzzle.tier.count, null);
      _paused = false;
      _score = null;
      _checked = null;
    });
  }

  void _exitPractice() => setState(() {
    _practice = false;
    _practiceMismatch = false;
    _puzzle = null;
    _score = null;
    _checked = null;
  });

  bool _practiceLocked(int row, bool isHouse) =>
      _teaching &&
      (row != _puzzle!.clues[_practiceStep].left.index ||
          isHouse != (_practiceStep == 0));

  void _pick(int value) {
    final (:row, :house) = _slot;
    final previousChoices = house ? _houses : _pets;
    if (_paused || storageLocked || _practiceLocked(row, house)) {
      return;
    }
    if (_teaching) {
      final clue = _puzzle!.clues[_practiceStep];
      if (value != clue.right.index) {
        setState(() => _practiceMismatch = true);
        FeedbackAudio.outcome(context, correct: false);
        return;
      }
      FeedbackAudio.outcome(context, correct: true);
      _practiceStep++;
      _practiceMismatch = false;
    }
    final choices = List<int?>.of(previousChoices);
    if (value < 0) {
      choices[row] = null;
    } else {
      final previous = choices.indexOf(value);
      if (previous >= 0 && previous != row) {
        choices[previous] = choices[row];
      }
      choices[row] = value;
    }
    if (_teaching) {
      _slot = (row: row, house: false);
    } else if (value >= 0) {
      _slot = _nextSlot(house ? choices : _houses, house ? _pets : choices);
    }
    _record(
      houses: house ? choices : _houses,
      pets: house ? _pets : choices,
      checked: false,
    );
  }

  /// The next empty place, in the same column first; the same one when all
  /// are filled.
  ({int row, bool house}) _nextSlot(List<int?> houses, List<int?> pets) {
    for (final house in [_slot.house, !_slot.house]) {
      final values = house ? houses : pets;
      for (var step = 1; step <= values.length; step++) {
        final row = (_slot.row + step) % values.length;
        if (values[row] == null) return (row: row, house: house);
      }
    }
    return _slot;
  }

  void _select(int row, bool house) {
    if (_paused || storageLocked || _practiceLocked(row, house)) return;
    setState(() => _slot = (row: row, house: house));
    // Going on after a check: the time counts again.
    if (_inForeground && _score != null) _trainingTime.start();
  }

  Future<void> _record({
    required List<int?> houses,
    required List<int?> pets,
    required bool checked,
  }) async {
    if (_paused || storageLocked) return;
    final session = _session;
    if (session != null) {
      final activeMs = _trainingTime.stop();
      await storeSession(() async {
        final saved = await widget.store.saveLogic(
          session,
          houses: houses,
          pets: pets,
          checked: checked,
          activeMs: activeMs,
        );
        if (!mounted) return;
        setState(() => _apply(saved));
        if (checked && !_paused) _playCheckFeedback();
        if (!checked) _startClockAfterFrame();
      }, retainForRetry: true);
      return;
    }
    setState(() {
      _houses = houses;
      _pets = pets;
      final answer = checked
          ? LogicPlacement(houses: houses.cast<int>(), pets: pets.cast<int>())
          : null;
      _checked = answer;
      _score = answer == null ? null : _puzzle!.score(answer);
    });
    if (checked) _playCheckFeedback();
  }

  void _playCheckFeedback() =>
      FeedbackAudio.outcome(context, correct: _score!.solved);

  void _startClockAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          _inForeground &&
          !_paused &&
          _score == null &&
          !storageLocked) {
        _trainingTime.start();
      }
    });
  }

  Future<void> _pause() async {
    if (_puzzle == null || _paused || (_score?.solved ?? false)) return;
    final activeMs = _trainingTime.stop();
    setState(() => _paused = true);
    final session = _session;
    if (session == null ||
        activeMs == null ||
        activeMs == session.activeMs ||
        storageLocked) {
      return;
    }
    await storeSession(() async {
      final saved = await widget.store.saveLogicActiveTime(session, activeMs);
      if (mounted) _session = saved;
    }, retainForRetry: true);
  }

  void _resume() {
    if (!_inForeground || storageLocked) return;
    setState(() {
      _paused = false;
      _restored = false;
    });
    _startClockAfterFrame();
  }

  Future<void> _leave() async {
    if (_leaving || storageBusy) return;
    _leaving = true;
    await _pause();
    if (!mounted) return;
    _leaving = false;
    if (!storageBusy && saveStatus == null) Navigator.of(context).pop();
  }

  Future<void> _discard(AppLocalizations copy) async {
    final session = _session;
    if (session == null || storageLocked) return;
    final confirmed = await confirmPlay(
      context,
      title: copy.discardTitle,
      body: copy.quitBody,
      stay: MaterialLocalizations.of(context).cancelButtonLabel,
      go: copy.discardSession,
    );
    if (!mounted || !confirmed) return;
    await storeSession(() async {
      await widget.store.discardLogic(session);
      if (!mounted) return;
      setState(() {
        _session = null;
        _trainingTime.restore(null);
        _puzzle = null;
        _paused = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final puzzle = _puzzle;
    final playing = puzzle != null && !_paused && !(_score?.solved ?? false);
    return PlayStages(
      skill: SkillAxis.logic,
      canPop:
          !storageBusy &&
          (_session?.activeMs == null ||
              _paused ||
              _session?.completedMs != null),
      onLeave: () => unawaited(_leave()),
      onPause: playing && !storageLocked ? _pause : null,
      child: _paused
          ? PlayPause(
              title: copy.logicTitle,
              message: _restored ? copy.logicRestored : copy.pauseHelp,
              notice: _notice(copy),
              onResume: storageLocked ? null : _resume,
              onLeave: storageBusy ? null : () => Navigator.maybePop(context),
              onDiscard: _session != null && !storageLocked
                  ? () => _discard(copy)
                  : null,
              rules: [copy.logicPremise, copy.logicSwapHelp],
            )
          : puzzle == null
          ? _intro(copy)
          : _showResult
          ? _result(copy)
          : _board(copy, puzzle),
    );
  }

  Widget? _notice(AppLocalizations copy) => playNotice(
    status: saveStatus,
    busy: storageBusy,
    reload: _load,
    retry: retryStoredSession,
  );

  Widget _intro(AppLocalizations copy) {
    final unavailable = saveStatus == SessionSaveStatus.unavailable;
    return PlaySetup(
      title: copy.logicTitle,
      rule: copy.logicPremise,
      notice: _notice(copy),
      locked: storageLocked,
      temporary: unavailable,
      startLabel: copy.logicStart,
      tutorialLabel: copy.logicPracticeStart,
      onStart: () {
        if (unavailable) {
          setState(() {
            clearStorageNotice();
            _temporary = true;
          });
        }
        _start();
      },
      onTutorial: storageLocked ? null : _startPractice,
      onLastResult: switch (_lastResult) {
        final result? => () => setState(() {
          _apply(result);
          _showResult = true;
        }),
        null => null,
      },
      children: [
        TierPicker(
          values: LogicTier.values,
          selected: _tier,
          locked: storageLocked,
          onSelected: (tier) => setState(() => _tier = tier),
        ),
      ],
    );
  }

  Widget _result(AppLocalizations copy) => PlayResult(
    title: copy.logicTitle,
    onBack: () => Navigator.maybePop(context),
    figure: copy.scoreCount(_score!.points, 100),
    marks: [_score!.solved],
    total: 1,
    lines: [copy.logicSolved(_score!.points)],
    buttons: [
      FilledButton(
        onPressed: storageLocked
            ? null
            : () {
                _showResult = false;
                _start(next: true);
              },
        child: Text(copy.logicNext, textAlign: TextAlign.center),
      ),
      OutlinedButton(
        onPressed: storageLocked
            ? null
            : () => setState(() {
                _showResult = false;
                _puzzle = null;
              }),
        child: Text(copy.logicSetup, textAlign: TextAlign.center),
      ),
    ],
  );

  Widget _board(AppLocalizations copy, LogicPuzzle puzzle) {
    final score = _score;
    final solved = score?.solved ?? false;
    final checked = _checked;
    final open = !solved && !storageLocked;
    final clues = _teaching ? [puzzle.clues[_practiceStep]] : puzzle.clues;
    final result = score == null
        ? null
        : _practice
        ? (solved ? copy.logicPracticeSolved : copy.logicPracticeReview)
        : solved
        ? copy.logicSolved(score.points)
        : copy.logicScore(
            score.correctEntries,
            score.totalEntries,
            score.points,
          );
    // How swapping works is on the pause screen.
    final help = _practice
        ? _practiceMismatch
              ? copy.logicPracticeTryAgain
              : switch (_practiceStep) {
                  0 => copy.logicPracticeHouse,
                  1 => copy.logicPracticePet,
                  _ => copy.logicPracticeContinue,
                }
        : _temporary
        ? copy.logicTemporaryHelp
        : null;
    final ask = PlayAsk(copy.logicClues, note: help);
    final rows = puzzle.tier.count;
    final filled = _houses.nonNulls.length + _pets.nonNulls.length;
    return PlayFrame(
      round: (_seed, _tier, _practice),
      hud: PlayHud(
        onPause: storageLocked || solved ? null : _pause,
        progress: filled / (rows * 2),
        figure: _practice ? copy.practice : '$filled/${rows * 2}',
      ),
      ask: result == null ? ask : PlayAsk(result),
      asks: [ask],
      minBoard: rows * 54 + 74 + 200,
      board: ReadAndAnswer(
        answerHeight: rows * 54 + 78,
        read: PlayClues(
          key: ValueKey((_seed, _tier, _practice, _teaching, _practiceStep)),
          [for (final clue in clues) _clueText(copy, clue)],
          ticks: !_teaching,
          marks: checked == null
              ? null
              : [for (final clue in clues) checked.satisfies(clue)],
          markLabel: copy.logicClueMismatch,
        ),
        answer: _answers(copy, puzzle, open),
      ),
      verdict: solved ? true : null,
      said: solved ? saidVerdict(context, true, result!) : null,
      action: FilledButton(
        onPressed: open && _complete && score == null
            ? () => _record(houses: _houses, pets: _pets, checked: true)
            : null,
        child: Text(copy.check),
      ),
      extras: _practice
          ? TextButton(
              onPressed: _exitPractice,
              child: Text(copy.practiceDone, textAlign: TextAlign.center),
            )
          : null,
      next: PlayNext(
        label: _practice ? copy.practiceDone : copy.viewResults,
        auto: false,
        go: storageLocked
            ? null
            : _practice
            ? _exitPractice
            : () => setState(() => _showResult = true),
      ),
      notice: _notice(copy),
    );
  }

  /// A row for each person with a place for the house and one for the pet,
  /// and what can go into the chosen place under them.
  Widget _answers(AppLocalizations copy, LogicPuzzle puzzle, bool open) {
    final count = puzzle.tier.count;
    String name(bool house, int value) =>
        house ? copy.logicHouse(value + 1) : _pet(copy, value);
    Widget slot(int row, bool house) {
      final value = (house ? _houses : _pets)[row];
      final can = open && !_practiceLocked(row, house);
      final chosen = can && _slot == (row: row, house: house);
      final field = house
          ? copy.logicHouseFor(_person(copy, row))
          : copy.logicPetFor(_person(copy, row));
      return PlayPiece(
        key: ValueKey('logic-${house ? 'house' : 'pet'}-$row'),
        quick: true,
        look: _score?.solved ?? false
            ? PieceLook.right
            : chosen
            ? PieceLook.lit
            : can
            ? PieceLook.idle
            : PieceLook.rest,
        face: PlayTone.plain,
        steady: true,
        selected: chosen,
        label: copy.logicChoiceLabel(
          field,
          value == null ? copy.logicChoose : name(house, value),
        ),
        onTap: can ? () => _select(row, house) : null,
        content: (look, ink) {
          final text = PieceText(
            value == null ? '?' : name(house, value),
            color: ink,
            size: 21,
          );
          return look == PieceLook.right
              ? PieceSeal(look: look, shrink: false, child: text)
              : text;
        },
      );
    }

    final house = _slot.house;
    final values = house ? _houses : _pets;
    final picks = open && !_practiceLocked(_slot.row, house);
    return Builder(
      builder: (context) => Column(
        spacing: 6,
        children: [
          for (var row = 0; row < count; row++)
            Expanded(
              child: Row(
                spacing: 8,
                children: [
                  Expanded(
                    flex: 3,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: PieceText(
                        _person(copy, row),
                        color: PlayTheme.of(context).ink,
                        size: 22,
                        pad: EdgeInsets.zero,
                      ),
                    ),
                  ),
                  Expanded(flex: 4, child: slot(row, true)),
                  Expanded(flex: 4, child: slot(row, false)),
                ],
              ),
            ),
          SizedBox(
            height: 66,
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: PlayPad(
                size: 20,
                gap: 6,
                direction: Directionality.of(context),
                face: PlayTheme.of(context).faces.first,
                rows: [
                  [
                    for (var value = 0; value < count; value++)
                      PadKey(
                        tapKey: ValueKey('logic-option-$value'),
                        text: name(house, value),
                        flex: 3,
                        // Taken ones can still be moved here.
                        look: picks && !values.contains(value)
                            ? PieceLook.idle
                            : PieceLook.rest,
                        onTap: picks && values[_slot.row] != value
                            ? () => _pick(value)
                            : null,
                      ),
                    PadKey(
                      icon: Icons.backspace_rounded,
                      label: copy.logicClear,
                      face: PlayTone.plain,
                      flex: 2,
                      onTap: picks && values[_slot.row] != null
                          ? () => _pick(-1)
                          : null,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static String _person(AppLocalizations copy, int index) =>
      [copy.logicAvery, copy.logicKai, copy.logicLinh, copy.logicMinh][index];

  static String _pet(AppLocalizations copy, int index) =>
      [copy.logicCat, copy.logicDog, copy.logicRabbit, copy.logicBird][index];

  static String _clueText(AppLocalizations copy, LogicClue clue) {
    String item(LogicItem item) => switch (item.group) {
      LogicGroup.person => _person(copy, item.index),
      LogicGroup.house => copy.logicHouse(item.index + 1),
      LogicGroup.pet => _pet(copy, item.index),
    };
    final left = item(clue.left);
    final right = item(clue.right);
    final anchorOnLeft = clue.left.group == LogicGroup.house;
    if (anchorOnLeft || clue.right.group == LogicGroup.house) {
      final occupant = anchorOnLeft ? right : left;
      final house = anchorOnLeft ? left : right;
      if (clue.kind == LogicClueKind.same) {
        return copy.logicClueAt(occupant, house);
      }
      if (clue.kind == LogicClueKind.different) {
        return copy.logicClueElsewhere(occupant, house);
      }
    }
    return switch (clue.kind) {
      LogicClueKind.same => copy.logicClueSame(left, right),
      LogicClueKind.different => copy.logicClueDifferent(left, right),
      LogicClueKind.before => copy.logicClueBefore(left, right),
      LogicClueKind.beside => copy.logicClueBeside(left, right),
    };
  }
}
