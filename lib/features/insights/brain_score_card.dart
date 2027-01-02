import 'package:flutter/material.dart';

import '../../core/storage/game_history.dart';
import '../../l10n/generated/app_localizations.dart';
import 'brain_score.dart';

/// The Brinzo-style headline card on the Insights tab: one overall practice
/// score, its tier, progress to the next tier, the weekly change and a small
/// chart of daily results. Practice score, not an IQ measure.
class BrainScoreCard extends StatefulWidget {
  const BrainScoreCard({required this.store, super.key});

  final GameHistoryStore store;

  @override
  State<BrainScoreCard> createState() => _BrainScoreCardState();
}

class _BrainScoreCardState extends State<BrainScoreCard> {
  int? _days = 7;

  late final Future<List<HistoryEntry>> _history = _read();

  Future<List<HistoryEntry>> _read() async {
    try {
      return await widget.store.historyForExport();
    } on HistoryExportTooLarge {
      // Very long histories: the latest sessions decide the score anyway.
      return (await widget.store.completedHistory(limit: 500)).entries;
    }
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return FutureBuilder<List<HistoryEntry>>(
      future: _history,
      builder: (context, snap) => _body(
        copy,
        snap.data ?? const <HistoryEntry>[],
        // A score of 0 is a claim; until the games are read there is none.
        known: snap.hasData,
      ),
    );
  }

  Widget _body(
    AppLocalizations copy,
    List<HistoryEntry> history, {
    required bool known,
  }) {
    final score = brainScore(history);
    final series = dailyScores(history, days: _days);
    final theme = Theme.of(context);
    final tierLabel = switch (score.tier) {
      BrainTier.beginner => copy.brainTierBeginner,
      BrainTier.intermediate => copy.brainTierIntermediate,
      BrainTier.advanced => copy.brainTierAdvanced,
      BrainTier.expert => copy.brainTierExpert,
    };
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      copy.brainScoreTitle,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      known ? '${score.value}' : '–',
                      style: theme.textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                    if (score.weeklyChange != 0)
                      Text(
                        score.weeklyChange > 0
                            ? copy.brainScoreWeeklyUp(score.weeklyChange)
                            : copy.brainScoreWeeklyDown(-score.weeklyChange),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: score.weeklyChange > 0
                              ? const Color(0xFF2E7D32)
                              : theme.colorScheme.error,
                        ),
                      ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Chip(
                      label: Text(tierLabel),
                      avatar: const Icon(Icons.military_tech_rounded, size: 18),
                    ),
                    if (score.pointsToNext case final left?)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          copy.brainScorePointsToNext(left),
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(height: 56, child: _Chart(series: series)),
            const SizedBox(height: 6),
            SegmentedButton<int?>(
              segments: [
                ButtonSegment(value: 7, label: Text(copy.brainScoreLast7d)),
                ButtonSegment(value: 30, label: Text(copy.brainScoreLast30d)),
                ButtonSegment(value: null, label: Text(copy.brainScoreAllTime)),
              ],
              selected: {_days},
              showSelectedIcon: false,
              onSelectionChanged: (picked) =>
                  setState(() => _days = picked.first),
            ),
            const SizedBox(height: 6),
            Text(
              copy.brainScoreNote,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Chart extends StatelessWidget {
  const _Chart({required this.series});

  final List<(DateTime, int)> series;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    return CustomPaint(
      painter: _ChartPainter(series: series, color: color),
      size: Size.infinite,
    );
  }
}

class _ChartPainter extends CustomPainter {
  const _ChartPainter({required this.series, required this.color});

  final List<(DateTime, int)> series;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final base = Paint()
      ..color = color.withValues(alpha: 0.25)
      ..style = PaintingStyle.fill;
    for (var x = 0.0; x < size.width; x += 10) {
      canvas.drawCircle(Offset(x + 4, size.height - 4), 1.2, base);
    }
    if (series.isEmpty) return;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final n = series.length;
    final width = size.width / (n + 2) / 1.2;
    for (var i = 0; i < n; i++) {
      final h = (series[i].$2 / 1000).clamp(0.05, 1.0) * (size.height - 8) + 4;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            // The first and the last bar end at the card's edges.
            xAt(i) * (size.width - width),
            size.height - h,
            width,
            h,
          ),
          const Radius.circular(3),
        ),
        paint,
      );
    }
  }

  double xAt(int i) => series.length == 1 ? 0.5 : i / (series.length - 1);

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.series != series || old.color != color;
}
