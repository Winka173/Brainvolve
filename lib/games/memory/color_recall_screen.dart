import 'dart:async';

import '../framework/candy_mark.dart';
import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'color_recall_rules.dart';
import 'color_recall_session.dart';

class ColorRecallScreen extends StatelessWidget {
  const ColorRecallScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final ColorRecallStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      ColorRecallRun,
      ColorRecallSession,
      ColorRecallConflict
    >(
      initialSeed: initialSeed,
      title: copy.colorRecallTitle,
      introduction: copy.colorRecallIntro,
      resultTitle: copy.colorRecallResult,
      resultSummary: (copy, run) => copy.colorRecallTotals(
        run.hits,
        run.opportunities,
        run.perfect,
        run.roundCount,
      ),
      tierDescription: (index) {
        final tier = ColorRecallTier.values[index];
        return copy.colorRecallScope(tier.rounds, tier.shortest, tier.longest);
      },
      practice: () => ColorRecallRun(const ColorRecallDeck.practice()),
      buildBoard: _board,
      actions: (
        active: store.activeColorRecall,
        latest: store.latestColorRecall,
        start: (seed, tier) => store.startColorRecall(
          seed: seed,
          tier: ColorRecallTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveColorRecall(session, action, activeMs: elapsed),
        saveTime: store.saveColorRecallTime,
        discard: store.discardColorRecall,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  ColorRecallRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final total = run.puzzle.cues.length;
  return switch (run.phase) {
    ColorRecallPhase.show => [
      ChoiceHeading(copy.colorRecallWatch),
      const SizedBox(height: 12),
      _Pulse(
        key: ValueKey((run.round, run.cueIndex)),
        symbol: run.currentCue,
        index: run.cueIndex,
        length: total,
        exposure: run.deck.cueDuration,
        gap: run.deck.gapDuration,
        next: act == null ? null : () => act(ColorRecallRun.nextCue),
      ),
    ],
    ColorRecallPhase.recall => [
      ChoiceHeading(copy.colorRecallEnter),
      const SizedBox(height: 8),
      Semantics(
        liveRegion: true,
        child: Text(copy.colorRecallCount(run.answer.length, total)),
      ),
      const SizedBox(height: 10),
      _sequence(context, run.answer, total),
      const SizedBox(height: 18),
      _responsePad(context, run, act),
      const SizedBox(height: 14),
      FilledButton(
        onPressed: act != null && run.canApply(ColorRecallRun.submitAction)
            ? () => act(ColorRecallRun.submitAction)
            : null,
        child: Text(copy.colorRecallCheck),
      ),
      TextButton(
        onPressed: act != null && run.canApply(ColorRecallRun.undoAction)
            ? () => act(ColorRecallRun.undoAction)
            : null,
        child: Text(copy.colorRecallUndo),
      ),
    ],
    ColorRecallPhase.review => [
      ChoiceHeading(copy.colorRecallGrade(run.roundHits, total)),
      const SizedBox(height: 12),
      Text(copy.colorRecallCorrectSequence),
      const SizedBox(height: 6),
      _sequence(context, run.puzzle.cues, total),
      const SizedBox(height: 12),
      Text(copy.colorRecallYourSequence),
      const SizedBox(height: 6),
      _sequence(context, run.answer, total, expected: run.puzzle.cues),
    ],
  };
}

Widget _sequence(
  BuildContext context,
  List<RecallSymbol> symbols,
  int length, {
  List<RecallSymbol>? expected,
}) {
  final copy = AppLocalizations.of(context);
  final colors = Theme.of(context).colorScheme;
  return Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      for (var index = 0; index < length; index++)
        if (index < symbols.length)
          Semantics(
            label: copy.colorRecallPosition(
              index + 1,
              copy.colorRecallSymbol(symbols[index].name),
            ),
            excludeSemantics: true,
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: _symbolBackground(colors, symbols[index]),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: colors.outlineVariant),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  _symbolIcon(symbols[index], colors.onSurface, 23),
                  if (expected != null && expected[index] != symbols[index])
                    PositionedDirectional(
                      end: 1,
                      top: 1,
                      child: Icon(
                        CandyIcons.cross,
                        size: 12,
                        color: colors.error,
                      ),
                    ),
                ],
              ),
            ),
          )
        else
          ExcludeSemantics(
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: colors.surfaceContainer,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: colors.outlineVariant),
              ),
            ),
          ),
    ],
  );
}

Widget _responsePad(
  BuildContext context,
  ColorRecallRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  return LayoutBuilder(
    builder: (context, limits) {
      final columns = limits.maxWidth >= 380 && run.puzzle.pad.length > 4
          ? 3
          : 2;
      const gap = 8.0;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final (index, symbol) in run.puzzle.pad.indexed)
            SizedBox(
              width: (limits.maxWidth - (columns - 1) * gap) / columns - .1,
              child: OutlinedButton(
                onPressed: act != null && run.canApply('$index')
                    ? () => act('$index')
                    : null,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(48, 72),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 8,
                  ),
                  backgroundColor: _symbolBackground(colors, symbol),
                  foregroundColor: colors.onSurface,
                  disabledBackgroundColor: colors.surfaceContainerLow,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _symbolIcon(symbol, colors.onSurface, 28),
                    const SizedBox(height: 4),
                    Text(
                      copy.colorRecallSymbol(symbol.name),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}

class _Pulse extends StatefulWidget {
  const _Pulse({
    required super.key,
    required this.symbol,
    required this.index,
    required this.length,
    required this.exposure,
    required this.gap,
    required this.next,
  });

  final RecallSymbol symbol;
  final int index;
  final int length;
  final Duration exposure;
  final Duration gap;
  final VoidCallback? next;

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> {
  Timer? _timer;
  bool _visible = true;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _timer = Timer(widget.exposure, () {
        setState(() => _visible = false);
        _timer = Timer(widget.gap, () {
          setState(() => _ready = true);
          widget.next?.call();
        });
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final label = copy.colorRecallSymbol(widget.symbol.name);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(copy.colorRecallCueProgress(widget.index + 1, widget.length)),
        const SizedBox(height: 10),
        Semantics(
          container: true,
          liveRegion: _visible,
          label: _visible
              ? copy.colorRecallPosition(widget.index + 1, label)
              : null,
          excludeSemantics: true,
          child: Container(
            constraints: const BoxConstraints(minHeight: 144),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: _visible
                  ? _symbolBackground(colors, widget.symbol)
                  : colors.surfaceContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: _visible
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _symbolIcon(widget.symbol, colors.onSurface, 56),
                      const SizedBox(height: 8),
                      Text(
                        label,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleLarge,
                      ),
                    ],
                  )
                : null,
          ),
        ),
        if (_ready && widget.next != null) ...[
          const SizedBox(height: 12),
          FilledButton(
            onPressed: widget.next,
            child: Text(copy.colorRecallContinue),
          ),
        ],
      ],
    );
  }
}

Color _symbolBackground(ColorScheme colors, RecallSymbol symbol) {
  final tint = switch (symbol) {
    RecallSymbol.sun => const Color(0xffdc8f02),
    RecallSymbol.moon => const Color(0xff7553c5),
    RecallSymbol.leaf => const Color(0xff278665),
    RecallSymbol.drop => const Color(0xff208cc4),
    RecallSymbol.star => const Color(0xffcf4d75),
    RecallSymbol.diamond => const Color(0xffd84b37),
  };
  return Color.lerp(colors.surface, tint, .27)!;
}

Widget _symbolIcon(RecallSymbol symbol, Color color, double size) =>
    ExcludeSemantics(
      child: Icon(
        switch (symbol) {
          RecallSymbol.sun => Icons.wb_sunny_rounded,
          RecallSymbol.moon => Icons.nightlight_round,
          RecallSymbol.leaf => Icons.eco_rounded,
          RecallSymbol.drop => Icons.water_drop_rounded,
          RecallSymbol.star => Icons.star_rounded,
          RecallSymbol.diamond => Icons.diamond_rounded,
        },
        color: color,
        size: size,
      ),
    );
