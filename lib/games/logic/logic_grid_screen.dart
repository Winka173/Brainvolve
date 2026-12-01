import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import 'logic_grid_rules.dart';

class LogicGridScreen extends StatefulWidget {
  const LogicGridScreen({super.key, required this.initialSeed});

  final int initialSeed;

  @override
  State<LogicGridScreen> createState() => _LogicGridScreenState();
}

class _LogicGridScreenState extends State<LogicGridScreen> {
  late int _seed = widget.initialSeed;
  late final AppLifecycleListener _lifecycle;
  LogicTier _tier = LogicTier.starter;
  LogicPuzzle? _puzzle;
  LogicPlacement? _checked;
  LogicScore? _score;
  List<int?> _houses = [];
  List<int?> _pets = [];
  bool _paused = false;

  bool get _complete => !_houses.contains(null) && !_pets.contains(null);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        if (state != AppLifecycleState.resumed &&
            _puzzle != null &&
            !(_score?.solved ?? false)) {
          setState(() => _paused = true);
        }
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _start({bool next = false}) {
    final seed = next ? (_seed + 104729 - 1) % LogicPuzzle.maxSeed + 1 : _seed;
    final puzzle = LogicPuzzle.generate(seed: seed, tier: _tier);
    setState(() {
      _seed = seed;
      _puzzle = puzzle;
      _houses = List.filled(_tier.count, null);
      _pets = List.filled(_tier.count, null);
      _score = null;
      _checked = null;
      _paused = false;
    });
  }

  void _pick(List<int?> assignments, int row, int? value) {
    if (value == null) return;
    setState(() {
      if (value < 0) {
        assignments[row] = null;
      } else {
        final previous = assignments.indexOf(value);
        if (previous >= 0 && previous != row) {
          assignments[previous] = assignments[row];
        }
        assignments[row] = value;
      }
      _score = null;
      _checked = null;
    });
  }

  void _check() {
    final answer = LogicPlacement(
      houses: _houses.cast<int>(),
      pets: _pets.cast<int>(),
    );
    setState(() {
      _checked = answer;
      _score = _puzzle!.score(answer);
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final puzzle = _puzzle;
    return Scaffold(
      appBar: AppBar(
        title: Text(copy.logicTitle),
        actions: [
          if (puzzle != null && !_paused && !(_score?.solved ?? false))
            IconButton(
              tooltip: copy.pause,
              onPressed: () => setState(() => _paused = true),
              icon: const Icon(Icons.pause_rounded),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, viewport) => Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: puzzle != null && !_paused ? 1000 : 540,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
                child: _paused
                    ? _pauseView(copy)
                    : puzzle == null
                    ? _intro(copy)
                    : _board(copy, puzzle, viewport.maxWidth >= 840),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _intro(AppLocalizations copy) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: colors.secondaryContainer,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: Icon(
                  Icons.home_work_outlined,
                  size: 42,
                  color: colors.onSecondaryContainer,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                copy.logicPremise,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colors.onSecondaryContainer,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Text(copy.difficulty, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            for (final tier in LogicTier.values)
              ChoiceChip(
                label: Text(switch (tier) {
                  LogicTier.starter => copy.starter,
                  LogicTier.standard => copy.standard,
                  LogicTier.advanced => copy.advanced,
                }),
                selected: tier == _tier,
                onSelected: (_) => setState(() => _tier = tier),
              ),
          ],
        ),
        const SizedBox(height: 18),
        FilledButton(onPressed: _start, child: Text(copy.logicStart)),
      ],
    );
  }

  Widget _pauseView(AppLocalizations copy) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const ExcludeSemantics(
          child: Icon(Icons.pause_circle_outline_rounded, size: 48),
        ),
        const SizedBox(height: 16),
        Text(
          copy.paused,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineMedium,
        ),
        const SizedBox(height: 8),
        Text(copy.pauseHelp, textAlign: TextAlign.center),
        const SizedBox(height: 22),
        FilledButton(
          onPressed: () => setState(() => _paused = false),
          child: Text(copy.resume),
        ),
      ],
    );
  }

  Widget _board(AppLocalizations copy, LogicPuzzle puzzle, bool wide) {
    final clues = _clues(copy, puzzle);
    final assignments = _assignments(copy, puzzle);
    return wide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 5, child: clues),
              const SizedBox(width: 26),
              Expanded(flex: 6, child: assignments),
            ],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [clues, const SizedBox(height: 24), assignments],
          );
  }

  Widget _clues(AppLocalizations copy, LogicPuzzle puzzle) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final checked = _checked;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(copy.logicClues, style: theme.textTheme.titleLarge),
          ),
          const SizedBox(height: 10),
          for (final clue in puzzle.clues)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (checked != null && !checked.satisfies(clue))
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: Icon(
                        Icons.error_outline_rounded,
                        size: 19,
                        color: colors.error,
                        semanticLabel: copy.logicClueMismatch,
                      ),
                    )
                  else
                    const Padding(
                      padding: EdgeInsetsDirectional.only(end: 8, top: 5),
                      child: Icon(Icons.fiber_manual_record, size: 8),
                    ),
                  Expanded(child: Text(_clueText(copy, clue))),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _assignments(AppLocalizations copy, LogicPuzzle puzzle) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final score = _score;
    final solved = score?.solved ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(copy.logicAssignments, style: theme.textTheme.titleLarge),
        ),
        const SizedBox(height: 8),
        Text(copy.logicSwapHelp, style: theme.textTheme.bodyMedium),
        const SizedBox(height: 14),
        for (var row = 0; row < puzzle.tier.count; row++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors.surfaceContainerLow,
                border: Border.all(color: colors.outlineVariant),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _person(copy, row),
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 7),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final house = _choice(
                          key: ValueKey('logic-house-$row'),
                          label: copy.logicHouseFor(_person(copy, row)),
                          values: _houses,
                          row: row,
                          names: [
                            for (var i = 0; i < puzzle.tier.count; i++)
                              copy.logicHouse(i + 1),
                          ],
                          locked: solved,
                        );
                        final pet = _choice(
                          key: ValueKey('logic-pet-$row'),
                          label: copy.logicPetFor(_person(copy, row)),
                          values: _pets,
                          row: row,
                          names: [
                            for (var i = 0; i < puzzle.tier.count; i++)
                              _pet(copy, i),
                          ],
                          locked: solved,
                        );
                        if (MediaQuery.textScalerOf(context).scale(16) > 24 ||
                            constraints.maxWidth < 265) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [house, const SizedBox(height: 8), pet],
                          );
                        }
                        return Row(
                          children: [
                            Expanded(child: house),
                            const SizedBox(width: 8),
                            Expanded(child: pet),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (score != null) ...[
          Semantics(
            liveRegion: true,
            child: Text(
              solved
                  ? copy.logicSolved(score.points)
                  : copy.logicScore(
                      score.correctEntries,
                      score.totalEntries,
                      score.points,
                    ),
              style: theme.textTheme.titleMedium,
            ),
          ),
          const SizedBox(height: 10),
        ],
        FilledButton(
          onPressed: solved
              ? () => _start(next: true)
              : (_complete ? _check : null),
          child: Text(solved ? copy.logicNext : copy.check),
        ),
        if (solved) ...[
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => setState(() => _puzzle = null),
            child: Text(copy.logicSetup),
          ),
        ],
      ],
    );
  }

  Widget _choice({
    required Key key,
    required String label,
    required List<int?> values,
    required int row,
    required List<String> names,
    required bool locked,
  }) {
    final copy = AppLocalizations.of(context);
    Widget named(String value) => Semantics(
      label: copy.logicChoiceLabel(label, value),
      child: ExcludeSemantics(child: Text(value)),
    );
    return InputDecorator(
      decoration: InputDecoration(
        label: ExcludeSemantics(child: Text(label)),
        isDense: true,
        border: const OutlineInputBorder(),
        floatingLabelBehavior: FloatingLabelBehavior.always,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          key: key,
          value: values[row],
          isExpanded: true,
          hint: named(copy.logicChoose),
          selectedItemBuilder: (_) => [
            named(copy.logicClear),
            ...names.map(named),
          ],
          items: [
            DropdownMenuItem(value: -1, child: Text(copy.logicClear)),
            for (var index = 0; index < names.length; index++)
              DropdownMenuItem(value: index, child: Text(names[index])),
          ],
          onChanged: locked ? null : (value) => _pick(values, row, value),
        ),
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
