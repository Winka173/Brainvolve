import 'dart:async';

import 'package:cognivia/games/framework/session_storage_state.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'checkpoint recovery serializes saves and distinguishes conflict and opening failure',
    (tester) async {
      final key = GlobalKey<_ProbeState>();
      await tester.pumpWidget(_Probe(key: key));
      final state = key.currentState!;
      final pending = Completer<void>();
      final first = state.run(() => pending.future);
      await tester.pump();
      expect(state.locked, isTrue);
      await state.run(() async => fail('Overlapping write must not execute.'));
      pending.completeError(Exception('failed write'));
      await first;
      await tester.pump();
      expect(state.status, SessionSaveStatus.failed);
      expect(state.locked, isFalse);
      expect(state.unavailableCalls, 0);
      await state.run(() async => throw const _Stale());
      expect(state.status, SessionSaveStatus.changed);
      expect(state.locked, isTrue);
      await state.run(
        () async => throw Exception('failed open'),
        opening: true,
      );
      expect(state.status, SessionSaveStatus.unavailable);
      expect(state.unavailableCalls, 1);
      await state.run(() async {});
      expect(state.status, isNull);
      expect(state.locked, isFalse);
    },
  );

  testWidgets('retry executes the retained action and drops a stale write', (
    tester,
  ) async {
    final key = GlobalKey<_ProbeState>();
    await tester.pumpWidget(_Probe(key: key));
    final state = key.currentState!;
    var calls = 0;
    await state.run(() async {
      calls++;
      if (calls == 1) throw Exception('write interrupted');
      throw const _Stale();
    }, retainForRetry: true);
    expect(state.status, SessionSaveStatus.failed);
    expect(state.locked, isTrue);
    await state.retry();
    expect(calls, 2);
    expect(state.status, SessionSaveStatus.changed);
    expect(state.locked, isTrue);
    await state.retry();
    expect(calls, 2);
    await state.run(() async {}, opening: true, retainForRetry: true);
    expect(state.status, isNull);
    expect(state.locked, isFalse);
  });
}

class _Stale implements Exception {
  const _Stale();
}

class _Probe extends StatefulWidget {
  const _Probe({super.key});

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends SessionStorageState<_Probe, _Stale> {
  int unavailableCalls = 0;

  bool get locked => storageLocked;
  SessionSaveStatus? get status => saveStatus;

  Future<void> run(
    Future<void> Function() operation, {
    bool opening = false,
    bool retainForRetry = false,
  }) =>
      storeSession(operation, opening: opening, retainForRetry: retainForRetry);

  Future<void> retry() => retryStoredSession();

  @override
  void onStorageUnavailable() => unavailableCalls++;

  @override
  Widget build(BuildContext context) => const SizedBox();
}
