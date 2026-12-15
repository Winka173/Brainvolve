import 'package:flutter/material.dart';

import '../../core/design/motion.dart';
import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'brevity_rules.dart';
import 'brevity_session.dart';
import 'word_builder_rules.dart';

class BrevityScreen extends StatelessWidget {
  const BrevityScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final BrevityStore store;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode == 'vi'
        ? WordLanguage.vietnamese
        : WordLanguage.english;
    return ChoiceTrainingScreen<BrevityRun, BrevitySession, BrevityConflict>(
      initialSeed: initialSeed,
      title: copy.brevityTitle,
      introduction: copy.brevityIntro,
      resultTitle: copy.brevityResult,
      resultSummary: (copy, run) =>
          copy.choiceCorrectCount(run.totalCorrect, run.roundCount),
      tierDescription: (index) =>
          copy.brevityScope(BrevityTier.values[index].rounds),
      practice: () => BrevityRun(BrevityDeck.practice(language)),
      buildBoard: _board,
      actions: (
        active: store.activeBrevity,
        latest: store.latestBrevity,
        start: (seed, tier) => store.startBrevity(
          seed: seed,
          tier: BrevityTier.values[tier],
          language: language,
        ),
        save: (session, action, elapsed) =>
            store.saveBrevity(session, action, activeMs: elapsed),
        saveTime: store.saveBrevityTime,
        discard: store.discardBrevity,
      ),
    );
  }
}

List<Widget> _board(
  BuildContext context,
  BrevityRun run,
  ValueChanged<String>? act,
) {
  final copy = AppLocalizations.of(context);
  final theme = Theme.of(context);
  final item = run.item;
  final input = run.reviewing ? null : act;
  return [
    Text(copy.languageContentReview, style: theme.textTheme.bodySmall),
    const SizedBox(height: 8),
    ChoiceHeading(
      run.reviewing
          ? (run.correct ? copy.brevityRight : copy.brevityWrong)
          : copy.brevityPrompt,
    ),
    const SizedBox(height: 12),
    Wrap(
      spacing: 6,
      runSpacing: 8,
      children: [
        for (final (i, word) in item.words.indexed)
          _Word(
            word: word,
            label: copy.brevityWord(i + 1, word),
            state: !run.reviewing
                ? _State.idle
                : i == item.extra
                ? _State.extra
                : i == run.picked
                ? _State.wrong
                : _State.idle,
            onTap: input != null && run.canApply(BrevityRun.wordAction(i))
                ? () => input(BrevityRun.wordAction(i))
                : null,
          ),
      ],
    ),
    if (run.reviewing) ...[
      const SizedBox(height: 12),
      Semantics(
        liveRegion: true,
        child: Text(copy.brevityTrimmed(item.trimmed)),
      ),
    ],
  ];
}

enum _State { idle, extra, wrong }

/// A tappable word. After grading, the unneeded word is struck through and
/// fades out of the sentence; a wrong pick is outlined in red.
class _Word extends StatelessWidget {
  const _Word({
    required this.word,
    required this.label,
    required this.state,
    required this.onTap,
  });

  final String word;
  final String label;
  final _State state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final chip = Material(
      color: switch (state) {
        _State.extra => const Color(0xffdcfce7),
        _State.wrong => scheme.errorContainer,
        _State.idle => scheme.surfaceContainerHigh,
      },
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
          color: state == _State.wrong ? scheme.error : scheme.outlineVariant,
          width: state == _State.idle ? 1 : 2,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Text(
              word,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                decoration: state == _State.extra
                    ? TextDecoration.lineThrough
                    : null,
                color: switch (state) {
                  _State.extra => const Color(0xff166534),
                  _State.wrong => scheme.onErrorContainer,
                  _State.idle => scheme.onSurface,
                },
              ),
            ),
          ),
        ),
      ),
    );
    final semantic = Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: chip,
    );
    if (state != _State.extra || Motion.still(context)) return semantic;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1, end: .45),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOut,
      builder: (context, t, child) => Opacity(opacity: t, child: child),
      child: semantic,
    );
  }
}
