import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/generated/app_localizations.dart';
import '../framework/choice_training_screen.dart';
import 'number_recall_rules.dart';
import 'number_recall_session.dart';

class NumberRecallScreen extends StatefulWidget {
  const NumberRecallScreen({
    super.key,
    required this.initialSeed,
    required this.store,
  });

  final int initialSeed;
  final NumberRecallStore store;

  @override
  State<NumberRecallScreen> createState() => _NumberRecallScreenState();
}

class _NumberRecallScreenState extends State<NumberRecallScreen> {
  ({int round, String value})? _draft;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final store = widget.store;
    return ChoiceTrainingScreen<
      NumberRecallRun,
      NumberRecallSession,
      NumberRecallConflict
    >(
      initialSeed: widget.initialSeed,
      title: copy.numberRecallTitle,
      introduction: copy.numberRecallIntro,
      resultTitle: copy.numberRecallResult,
      resultSummary: (copy, run) => copy.numberRecallTotals(
        run.hits,
        run.opportunities,
        run.perfect,
        run.roundCount,
      ),
      tierDescription: (index) {
        final tier = NumberRecallTier.values[index];
        return copy.numberRecallScope(tier.rounds, tier.shortest, tier.longest);
      },
      practice: () {
        _draft = null;
        return NumberRecallRun(const NumberRecallDeck.practice());
      },
      buildBoard: _board,
      actions: (
        active: store.activeNumberRecall,
        latest: store.latestNumberRecall,
        start: (seed, tier) {
          _draft = null;
          return store.startNumberRecall(
            seed: seed,
            tier: NumberRecallTier.values[tier],
          );
        },
        save: (session, action, elapsed) =>
            store.saveNumberRecall(session, action, activeMs: elapsed),
        saveTime: store.saveNumberRecallTime,
        discard: store.discardNumberRecall,
      ),
    );
  }

  List<Widget> _board(
    BuildContext context,
    NumberRecallRun run,
    ValueChanged<String>? act,
  ) {
    final copy = AppLocalizations.of(context);
    final draft = _draft;
    return switch (run.phase) {
      NumberRecallPhase.study => [
        _NumberExposure(
          key: ValueKey(run.round),
          digits: run.digits,
          duration: run.deck.exposure,
          hide: act == null ? null : () => act(NumberRecallRun.hideAction),
        ),
      ],
      NumberRecallPhase.entry => [
        ChoiceHeading(copy.numberRecallEnter),
        const SizedBox(height: 8),
        Text(copy.numberRecallLength(run.digits.length)),
        const SizedBox(height: 16),
        _DigitEntry(
          length: run.digits.length,
          initial: draft?.round == run.round ? draft!.value : '',
          saveDraft: (value) => _draft = (round: run.round, value: value),
          submit: act,
        ),
      ],
      NumberRecallPhase.review => [
        ChoiceHeading(
          copy.numberRecallGrade(run.currentHits, run.digits.length),
        ),
        const SizedBox(height: 10),
        Text(copy.numberRecallExpected(_grouped(run.digits))),
        const SizedBox(height: 6),
        Text(copy.numberRecallEntered(_grouped(run.answer!))),
      ],
    };
  }
}

String _grouped(String value) => NumberRecallDeck.groups(value).join(' · ');

class _NumberExposure extends StatefulWidget {
  const _NumberExposure({
    super.key,
    required this.digits,
    required this.duration,
    required this.hide,
  });

  final String digits;
  final Duration duration;
  final VoidCallback? hide;

  @override
  State<_NumberExposure> createState() => _NumberExposureState();
}

class _NumberExposureState extends State<_NumberExposure> {
  Timer? _timer;
  bool _exposed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _timer = Timer(widget.duration, () {
        setState(() => _exposed = false);
        widget.hide?.call();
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
    final groups = NumberRecallDeck.groups(widget.digits);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ChoiceHeading(
          _exposed ? copy.numberRecallStudy : copy.numberRecallHidden,
        ),
        const SizedBox(height: 8),
        if (_exposed) ...[
          Text(copy.numberRecallExposure),
          const SizedBox(height: 18),
          Semantics(
            container: true,
            liveRegion: true,
            label: copy.numberRecallCue(
              groups.map((group) => group.split('').join(' ')).join(', '),
            ),
            excludeSemantics: true,
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final group in groups)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      group,
                      style: theme.textTheme.headlineLarge?.copyWith(
                        color: colors.onPrimaryContainer,
                        letterSpacing: 2,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ] else
          FilledButton(
            onPressed: widget.hide,
            child: Text(copy.numberRecallContinue),
          ),
      ],
    );
  }
}

class _DigitEntry extends StatefulWidget {
  const _DigitEntry({
    required this.length,
    required this.initial,
    required this.saveDraft,
    required this.submit,
  });

  final int length;
  final String initial;
  final ValueChanged<String> saveDraft;
  final ValueChanged<String>? submit;

  @override
  State<_DigitEntry> createState() => _DigitEntryState();
}

class _DigitEntryState extends State<_DigitEntry> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _ready =>
      widget.submit != null && _controller.text.length == widget.length;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _controller,
          enabled: widget.submit != null,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.done,
          autocorrect: false,
          enableSuggestions: false,
          maxLength: widget.length,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          onChanged: (value) {
            widget.saveDraft(value);
            setState(() {});
          },
          onSubmitted: (value) {
            if (_ready) widget.submit!(value);
          },
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
            labelText: copy.numberRecallInput,
          ),
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: _ready ? () => widget.submit!(_controller.text) : null,
          child: Text(copy.numberRecallCheck),
        ),
      ],
    );
  }
}
