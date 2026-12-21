import 'dart:convert';

import 'package:flutter/foundation.dart';

/// Kids mode: one extra try before an answer is revealed, no answer timer,
/// slightly larger text. Saved as the `kids_mode` app flag.
final kidsMode = ValueNotifier<bool>(false);

/// Sessions finished in kids mode, as `<gameId>:<sessionId>`. A second try
/// makes their scores easier, so they stay out of personal bests, the brain
/// score and the shared percentile pool. Saved as `text.kids_sessions`.
final kidsSessions = ValueNotifier<Set<String>>(const {});

/// The most kids-mode sessions remembered (oldest dropped first).
const kidsSessionLimit = 2000;

String kidsSessionKey(String gameId, String sessionId) => '$gameId:$sessionId';

bool isKidsSession(String gameId, String sessionId) =>
    kidsSessions.value.contains(kidsSessionKey(gameId, sessionId));

void markKidsSession(String gameId, String sessionId) {
  final key = kidsSessionKey(gameId, sessionId);
  if (kidsSessions.value.contains(key)) return;
  final next = [...kidsSessions.value, key];
  kidsSessions.value = next
      .skip(next.length > kidsSessionLimit ? next.length - kidsSessionLimit : 0)
      .toSet();
}

String encodeKidsSessions(Set<String> keys) => jsonEncode(keys.toList());

Set<String> decodeKidsSessions(String? json) {
  if (json == null) return const {};
  try {
    final value = jsonDecode(json);
    return value is List ? value.whereType<String>().toSet() : const {};
  } on FormatException {
    return const {};
  }
}
