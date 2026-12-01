abstract interface class ReferenceSession {
  String get id;
  int get revision;
  int? get completedMs;
  Map<String, Object?> toRow();
}
