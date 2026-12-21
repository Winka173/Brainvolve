import 'package:flutter/material.dart';

import '../framework/candy_mark.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import '../memory/symbol_recall_art.dart';
import '../memory/symbol_recall_rules.dart';
import 'symbol_scanner_rules.dart';
import 'symbol_scanner_session.dart';

class SymbolScannerScreen extends StatefulWidget {
  const SymbolScannerScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final SymbolScannerStore store;

  @override
  State<SymbolScannerScreen> createState() => _SymbolScannerScreenState();
}

class _SymbolScannerScreenState extends State<SymbolScannerScreen> {
  var _mode = SymbolScannerMode.selfPaced;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final store = widget.store;
    return ChoiceTrainingScreen<
      SymbolScannerRun,
      SymbolScannerSession,
      SymbolScannerConflict
    >(
      initialSeed: widget.initialSeed,
      title: copy.symbolScannerTitle,
      introduction: copy.symbolScannerIntro,
      resultTitle: copy.symbolScannerResult,
      resultSummary: (copy, run) =>
          copy.symbolScannerGrade(run.hits, run.missed, run.mistakes),
      tierDescription: (index) {
        final tier = SymbolScannerTier.values[index];
        return copy.symbolScannerScope(
          tier.rounds,
          tier.quota.length,
          tier.density,
        );
      },
      setupExtra: _modePicker,
      practice: () => SymbolScannerRun(
        SymbolScannerDeck.practice(),
        SymbolScannerMode.selfPaced,
      ),
      buildBoard: _board,
      actions: (
        active: store.activeSymbolScanner,
        latest: store.latestSymbolScanner,
        start: (seed, tier) => store.startSymbolScanner(
          seed: seed,
          tier: SymbolScannerTier.values[tier],
          mode: _mode,
        ),
        save: (session, action, elapsed) =>
            store.saveSymbolScanner(session, action, activeMs: elapsed),
        saveTime: store.saveSymbolScannerTime,
        discard: store.discardSymbolScanner,
      ),
    );
  }

  Widget _modePicker(BuildContext context, bool locked) {
    final copy = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChoiceHeading(copy.symbolScannerMode),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            for (final mode in SymbolScannerMode.values)
              ChoiceChip(
                selected: _mode == mode,
                label: Text(
                  mode == SymbolScannerMode.timed
                      ? copy.symbolScannerTimed
                      : copy.symbolScannerSelfPaced,
                ),
                onSelected: locked ? null : (_) => setState(() => _mode = mode),
              ),
          ],
        ),
      ],
    );
  }
}

List<Widget> _board(
  BuildContext context,
  SymbolScannerRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  final cue = run.panel.cue;
  return [
    ChoiceHeading(copy.symbolScannerTarget),
    const SizedBox(height: 7),
    DecoratedBox(
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Padding(
        padding: const EdgeInsets.all(9),
        child: Wrap(
          spacing: 7,
          runSpacing: 5,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            ExcludeSemantics(child: RecallGlyphArt(cue, size: 38)),
            Text(_glyph(copy, cue), style: theme.textTheme.titleSmall),
          ],
        ),
      ),
    ),
    const SizedBox(height: 13),
    if (!run.started) ...[
      if (run.timed)
        Text(copy.symbolScannerTimedHelp(run.deck.tier.rowMs / 1000)),
      const SizedBox(height: 5),
      FilledButton(
        onPressed: act == null ? null : () => act(SymbolScannerRun.beginAction),
        child: Text(copy.symbolScannerBegin),
      ),
    ] else if (run.reviewing) ...[
      ChoiceHeading(copy.symbolScannerReview),
      for (final (index, row) in run.panelReview.indexed) ...[
        const SizedBox(height: 8),
        Text(
          copy.symbolScannerLine(index + 1, run.panel.lines.length),
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: 4),
        _ScanCells(
          glyphs: run.panel.lines[index].glyphs,
          marked: row.picked,
          answers: row.matches,
        ),
      ],
    ] else if (run.timed)
      _PacedLine(
        key: ValueKey((run.round, run.currentLine)),
        run: run,
        act: act,
      )
    else
      _OpenLine(run: run, act: act),
  ];
}

class _OpenLine extends StatelessWidget {
  const _OpenLine({required this.run, required this.act, this.meter});

  final SymbolScannerRun run;
  final ValueChanged<String>? act;
  final Widget? meter;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final last = run.currentLine + 1 == run.panel.lines.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          copy.symbolScannerLine(run.currentLine + 1, run.panel.lines.length),
        ),
        if (meter != null) ...[const SizedBox(height: 6), meter!],
        const SizedBox(height: 9),
        _ScanCells(glyphs: run.line.glyphs, marked: run.picked, act: act),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: act == null
              ? null
              : () => act!(SymbolScannerRun.nextLineAction),
          child: Text(last ? copy.symbolScannerCheck : copy.symbolScannerNext),
        ),
      ],
    );
  }
}

class _PacedLine extends StatefulWidget {
  const _PacedLine({required super.key, required this.run, required this.act});

  final SymbolScannerRun run;
  final ValueChanged<String>? act;

  @override
  State<_PacedLine> createState() => _PacedLineState();
}

class _PacedLineState extends State<_PacedLine>
    with SingleTickerProviderStateMixin {
  late final _meter = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.run.deck.tier.rowMs),
    value: 1 - widget.run.remainingMs / widget.run.deck.tier.rowMs,
    animationBehavior: AnimationBehavior.preserve,
  );
  var _sent = false;

  @override
  void initState() {
    super.initState();
    _meter.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() {});
        _sealAfterFrame();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_meter.isCompleted) {
        _sealAfterFrame();
      } else {
        _meter.forward();
      }
    });
  }

  @override
  void didUpdateWidget(covariant _PacedLine oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_meter.isCompleted && widget.act != null) _sealAfterFrame();
  }

  void _sealAfterFrame() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted || _sent) return;
    final act = widget.act;
    if (act == null) return;
    _sent = true;
    act(SymbolScannerRun.nextLineAction);
  });

  @override
  void dispose() {
    _meter.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _OpenLine(
    run: widget.run,
    act: _meter.isCompleted ? null : widget.act,
    meter: ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _meter,
        builder: (context, _) =>
            LinearProgressIndicator(value: 1 - _meter.value),
      ),
    ),
  );
}

class _ScanCells extends StatelessWidget {
  const _ScanCells({
    required this.glyphs,
    required this.marked,
    this.answers,
    this.act,
  });

  final List<RecallGlyph> glyphs;
  final Set<int> marked;
  final Set<int>? answers;
  final ValueChanged<String>? act;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 7,
    runSpacing: 6,
    children: [
      for (final (index, glyph) in glyphs.indexed) _cell(context, index, glyph),
    ],
  );

  Widget _cell(BuildContext context, int index, RecallGlyph glyph) {
    final copy = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final chose = marked.contains(index);
    final answer = answers;
    final match = answer?.contains(index) ?? false;
    final mismatch = answer != null && chose != match;
    final label = copy.symbolScannerCell(index + 1, _glyph(copy, glyph));
    final fill = mismatch
        ? colors.errorContainer
        : chose
        ? colors.primaryContainer
        : colors.surfaceContainerLow;
    final icon = mismatch
        ? match
              ? Icons.add_circle_outline
              : CandyIcons.cross
        : chose
        ? CandyIcons.check
        : null;
    final picture = SizedBox(
      width: 72,
      height: 59,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Center(child: RecallGlyphArt(glyph, size: 44)),
          if (icon != null)
            PositionedDirectional(
              end: 3,
              top: 3,
              child: Icon(
                icon,
                size: 15,
                color: mismatch ? colors.onErrorContainer : colors.primary,
              ),
            ),
        ],
      ),
    );
    if (answer != null) {
      final verdict = match
          ? chose
                ? copy.symbolScannerHit
                : copy.symbolScannerMissed
          : chose
          ? copy.symbolScannerMistake
          : copy.symbolScannerIgnored;
      return Semantics(
        container: true,
        excludeSemantics: true,
        label: copy.symbolScannerReviewed(label, verdict),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(8),
          ),
          child: picture,
        ),
      );
    }
    return MergeSemantics(
      child: Semantics(
        checked: chose,
        child: OutlinedButton(
          onPressed: act == null
              ? null
              : () => act!(SymbolScannerRun.mark(index)),
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.zero,
            backgroundColor: fill,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          child: Semantics(
            excludeSemantics: true,
            label: label,
            child: picture,
          ),
        ),
      ),
    );
  }
}

String _glyph(AppLocalizations copy, RecallGlyph glyph) =>
    copy.symbolRecallDescribe(
      copy.symbolRecallShape(glyph.shape.name),
      copy.symbolRecallDetail(glyph.detail.name),
    );
