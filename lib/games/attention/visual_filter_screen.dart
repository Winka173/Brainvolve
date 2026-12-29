import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/buffered_round_input.dart';
import '../framework/play/play.dart';
import '../framework/choice_training_screen.dart';
import '../memory/memory_matrix_grid.dart';
import '../memory/memory_matrix_rules.dart';
import 'visual_filter_rules.dart';
import 'visual_filter_session.dart';

class VisualFilterScreen extends StatelessWidget {
  const VisualFilterScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final VisualFilterStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ChoiceTrainingScreen<
      VisualFilterRun,
      VisualFilterSession,
      VisualFilterConflict
    >(
      initialSeed: initialSeed,
      title: copy.visualFilterTitle,
      introduction: copy.visualFilterIntro,
      resultTitle: copy.visualFilterResult,
      resultSummary: (copy, run) =>
          copy.visualFilterSummary(run.hits, run.misses, run.falseMarks),
      tierDescription: (index) {
        final tier = VisualFilterTier.values[index];
        return copy.visualFilterScope(tier.rounds, tier.tiles);
      },
      practice: () => VisualFilterRun(VisualFilterDeck.practice()),
      playRound: _play,
      actions: (
        active: store.activeVisualFilter,
        latest: store.latestVisualFilter,
        start: (seed, tier) => store.startVisualFilter(
          seed: seed,
          tier: VisualFilterTier.values[tier],
        ),
        save: (session, action, elapsed) =>
            store.saveVisualFilter(session, action, activeMs: elapsed),
        saveTime: store.saveVisualFilterTime,
        discard: store.discardVisualFilter,
      ),
    );
  }
}

PlayRound _play(
  BuildContext context,
  VisualFilterRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);

  final panel = run.panel;
  final rule = panel.rule;
  final picked = run.picked;
  final review = run.reviewing;
  final answers = review ? panel.matches : const <int>{};
  final title = switch (rule.join) {
    FilterJoin.both => copy.visualFilterBoth,
    FilterJoin.either => copy.visualFilterEither,
    FilterJoin.exactlyOne => copy.visualFilterExclusive,
  };
  final large = PlayAsk.tight(context);
  final ask = PlayAsk(
    title,
    note: copy.visualFilterSelected(picked.length),
    brief: large,
  );
  final summary = PlayAsk(
    title,
    note: copy.visualFilterSummary(
      picked.intersection(answers).length,
      answers.difference(picked).length,
      picked.difference(answers).length,
    ),
    brief: large,
  );
  final n = panel.tiles.length;
  final wide =
      PlayFrame.sideways(context) || MediaQuery.sizeOf(context).width >= 600;
  final columns = n == 15
      ? (wide ? 5 : 3)
      : n == 8 || n == 12
      ? 4
      : 3;
  final narrow = MediaQuery.sizeOf(context).width < 360;
  final across = narrow && columns == 4 ? (n == 8 ? 2 : 3) : columns;
  return PlayRound(
    ask: review ? summary : ask,
    asks: [ask, summary],
    said: review ? summary.note : null,
    minBoard: (n / across).ceil() * 55.0 + (large ? 190 : 128),
    action: FilledButton(
      onPressed: act == null ? null : () => act(VisualFilterRun.checkAction),
      child: Text(copy.visualFilterCheck, textAlign: TextAlign.center),
    ),
    board: BufferedRoundInput(
      run: run,
      send: act,
      builder: (context, queue) => Column(
        spacing: 12,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: large ? 124 : 104),
            child: _RuleCard(rule),
          ),
          Expanded(
            child: PlayGrid(
              count: n,
              columns: across,
              builder: (context, i) {
                final tile = panel.tiles[i];
                final mine = picked.contains(i), target = answers.contains(i);
                final name = copy.visualFilterCard(
                  i + 1,
                  matrixShapeName(copy, tile.shape),
                  matrixTextureName(copy, tile.texture),
                  tile.quantity,
                );
                return PlayPiece(
                  order: i,
                  look: markLook(marked: mine, target: target, graded: review),
                  face: PlayTheme.of(context).face(run.round),
                  selected: review ? null : mine,
                  label: switch ((review, mine, target)) {
                    (false, false, _) => name,
                    (false, true, _) => copy.visualFilterCardSelected(name),
                    (true, true, true) => copy.visualFilterCardCorrect(name),
                    (true, false, true) => copy.visualFilterCardMissed(name),
                    (true, true, false) => copy.visualFilterCardExtra(name),
                    (true, false, false) => copy.visualFilterCardDifferent(
                      name,
                    ),
                  },
                  onTap: review ? null : () => queue(VisualFilterRun.mark(i)),
                  content: (look, ink) => MarkFace(
                    look,
                    ink,
                    child: Padding(
                      padding: const EdgeInsets.all(7),
                      child: PieceInk(
                        ink,
                        child: FittedBox(
                          child: Row(
                            children: [
                              for (var k = 0; k < tile.quantity; k++)
                                MemoryMatrixToken(
                                  shape: tile.shape,
                                  texture: tile.texture,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}

/// The two traits to look for, and the number that never counts.
class _RuleCard extends StatelessWidget {
  const _RuleCard(this.rule);

  final VisualFilterRule rule;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final ink = PlayTheme.of(context).ink;
    Widget trait(MatrixShape shape, MatrixTexture texture, String label) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        PieceInk(
          ink,
          child: MemoryMatrixToken(shape: shape, texture: texture),
        ),
        Flexible(child: Text(label, style: playText(context, 16))),
      ],
    );
    return PlayWell(
      radius: 18,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.4,
          child: LayoutBuilder(
            builder: (context, box) => FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: box.maxWidth,
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 18,
                  runSpacing: 4,
                  children: [
                    trait(
                      rule.shape,
                      MatrixTexture.outline,
                      copy.visualFilterShape(matrixShapeName(copy, rule.shape)),
                    ),
                    trait(
                      MatrixShape.square,
                      rule.texture,
                      copy.visualFilterTexture(
                        matrixTextureName(copy, rule.texture),
                      ),
                    ),
                    if (rule.excluded case final count?)
                      Text(
                        copy.visualFilterExclude(count),
                        style: playText(context, 16, weight: FontWeight.w800),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
