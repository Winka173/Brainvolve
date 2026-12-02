import 'package:flutter/material.dart';

import '../../core/storage/game_history.dart';
import '../../l10n/generated/app_localizations.dart';

class TrainingActivityScreen extends StatefulWidget {
  const TrainingActivityScreen({super.key, required this.store});

  final GameHistoryStore store;

  @override
  State<TrainingActivityScreen> createState() => _TrainingActivityScreenState();
}

class _TrainingActivityScreenState extends State<TrainingActivityScreen> {
  HistoryWindow _window = HistoryWindow.week;
  late Future<List<HistoryActivityDay>> _activity = _read();

  Future<List<HistoryActivityDay>> _read() =>
      widget.store.historyActivity(_window, asOf: DateTime.now());

  void _load(HistoryWindow window) {
    setState(() {
      _window = window;
      _activity = _read();
    });
  }

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(copy.activityTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: FutureBuilder<List<HistoryActivityDay>>(
              future: _activity,
              builder: (context, snapshot) {
                final ready = snapshot.connectionState == ConnectionState.done;
                final days = ready
                    ? snapshot.data
                          ?.where((day) => day.completions > 0)
                          .toList()
                    : null;
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
                  itemCount: 1 + (days?.length ?? 0),
                  itemBuilder: (context, index) {
                    if (index != 0) return _ActivityDay(day: days![index - 1]);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(copy.activityLocalDates),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            for (final window in HistoryWindow.values)
                              ChoiceChip(
                                label: Text(copy.activityWindow(window.days)),
                                selected: window == _window,
                                onSelected: (selected) {
                                  if (selected) _load(window);
                                },
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (!ready)
                          LinearProgressIndicator(
                            semanticsLabel: copy.historyLoading,
                          )
                        else if (days == null) ...[
                          Semantics(
                            liveRegion: true,
                            child: Text(copy.historyLoadFailed),
                          ),
                          TextButton(
                            onPressed: () => _load(_window),
                            child: Text(copy.activityRetry),
                          ),
                        ] else if (days.isEmpty)
                          Semantics(
                            liveRegion: true,
                            child: Text(copy.activityEmpty),
                          )
                        else
                          _ActivitySummary(days: days),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _ActivitySummary extends StatelessWidget {
  const _ActivitySummary({required this.days});

  final List<HistoryActivityDay> days;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    var completed = 0;
    var measured = 0;
    var activeMs = 0;
    for (final day in days) {
      completed += day.completions;
      measured += day.measuredSessions;
      activeMs += day.activeMs ?? 0;
    }
    final seconds = activeMs ~/ Duration.millisecondsPerSecond;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Semantics(
          liveRegion: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 20,
                runSpacing: 4,
                children: [
                  Text(
                    copy.activitySessionsTotal(completed),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(copy.activityDays(days.length)),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                measured == 0
                    ? copy.activityTimeUnavailable
                    : copy.activityActiveTime(
                        seconds ~/ Duration.secondsPerMinute,
                        seconds % Duration.secondsPerMinute,
                      ),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                measured == 0
                    ? copy.activityTimeMissing
                    : copy.activityTimeCoverage(measured, completed),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActivityDay extends StatelessWidget {
  const _ActivityDay({required this.day});

  final HistoryActivityDay day;

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12),
      leading: const Icon(Icons.event_available_outlined),
      title: Text(MaterialLocalizations.of(context).formatFullDate(day.date)),
      subtitle: Text(copy.historyExportCount(day.completions)),
    );
  }
}
