abstract interface class ReferenceSession {
  String get id;
  int get revision;
  int? get completedMs;
  Map<String, Object?> toRow();
}

abstract interface class MeasuredReferenceSession implements ReferenceSession {
  int? get activeMs;
}

abstract interface class OrderedReferenceSession<T>
    implements ReferenceSession {
  bool isPrefixOf(T other);
}
