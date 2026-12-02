import 'garden_layout.dart';

final class GardenSnapshot {
  const GardenSnapshot({
    required this.layout,
    required this.revision,
    required this.skills,
    this.previous,
  });

  final GardenLayout layout;
  final GardenLayout? previous;
  final int revision;
  final int skills;
}

abstract interface class GardenStore {
  Future<GardenSnapshot> openGarden();
  Future<GardenSnapshot> saveGarden(GardenSnapshot previous, GardenLayout next);
  Future<GardenSnapshot> undoGarden(GardenSnapshot previous);
}

final class GardenLayoutConflict implements Exception {
  const GardenLayoutConflict();
}
