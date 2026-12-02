import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import 'training_reminder.dart';

class TrainingReminderScreen extends StatefulWidget {
  const TrainingReminderScreen({super.key, required this.reminders});

  final TrainingReminders reminders;

  @override
  State<TrainingReminderScreen> createState() => _TrainingReminderScreenState();
}

class _TrainingReminderScreenState extends State<TrainingReminderScreen> {
  late final AppLifecycleListener _lifecycle;
  TrainingReminderState? _state;
  bool _loaded = false;
  bool _busy = false;
  bool _error = false;
  bool _permissionAttempted = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _refresh);
    _refresh();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _run(Future<TrainingReminderState?> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = false;
    });
    try {
      final state = await action();
      if (mounted) {
        setState(() {
          _state = state;
          _loaded = true;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _error = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _refresh() => _run(widget.reminders.read);

  Future<void> _chooseTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: _time(_state?.minutes ?? 18 * 60),
    );
    if (!mounted || time == null) return;
    final message = AppLocalizations.of(context).reminderNotification;
    _permissionAttempted = true;
    await _run(
      () => widget.reminders.schedule(
        time.hour * 60 + time.minute,
        message: message,
      ),
    );
  }

  Future<void> _openSettings() async {
    try {
      await widget.reminders.openSettings();
    } catch (_) {
      if (mounted) setState(() => _error = true);
    }
  }

  TimeOfDay _time(int minutes) =>
      TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60);

  @override
  Widget build(BuildContext context) {
    final copy = AppLocalizations.of(context);
    final state = _state;
    final minutes = state?.minutes;
    final time = minutes == null ? null : _time(minutes).format(context);
    final blocked =
        state != null &&
        !state.allowed &&
        (_permissionAttempted || time != null);
    return Scaffold(
      appBar: AppBar(title: Text(copy.reminderTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_busy)
                  LinearProgressIndicator(semanticsLabel: copy.reminderLoading),
                if (_error) ...[
                  Semantics(liveRegion: true, child: Text(copy.reminderError)),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      onPressed: _refresh,
                      child: Text(copy.settingsRetry),
                    ),
                  ),
                ],
                if (_loaded && state == null) Text(copy.reminderUnsupported),
                if (state != null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              time == null
                                  ? copy.reminderOff
                                  : blocked
                                  ? copy.reminderPaused(time)
                                  : copy.reminderDaily(time),
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            blocked
                                ? copy.reminderBlocked
                                : copy.reminderDescription,
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: [
                              FilledButton.icon(
                                onPressed: _busy ? null : _chooseTime,
                                icon: const Icon(Icons.schedule_rounded),
                                label: Text(
                                  time == null
                                      ? copy.reminderSet
                                      : copy.reminderChange,
                                ),
                              ),
                              if (time != null)
                                OutlinedButton(
                                  onPressed: _busy
                                      ? null
                                      : () => _run(widget.reminders.cancel),
                                  child: Text(copy.reminderTurnOff),
                                ),
                              if (blocked)
                                TextButton(
                                  onPressed: _busy ? null : _openSettings,
                                  child: Text(copy.reminderSystemSettings),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
