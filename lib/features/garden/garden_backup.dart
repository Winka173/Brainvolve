import 'garden_layout.dart';
import 'garden_store.dart';

final class GardenBackup {
  GardenBackup({required this.skills, required this.layout, this.previous}) {
    if (skills < 0 ||
        skills > 10 ||
        [
          ...layout.placements,
          ...?previous?.placements,
        ].any((placement) => placement.decor.skillsRequired > skills)) {
      throw const FormatException('Invalid garden inventory in backup.');
    }
  }

  factory GardenBackup.fromSnapshot(GardenSnapshot snapshot) => GardenBackup(
    skills: snapshot.skills,
    layout: snapshot.layout,
    previous: snapshot.previous,
  );

  factory GardenBackup.decode(Object? input) {
    if (input is! Map<String, dynamic> ||
        input.length != 3 ||
        !input.keys.every(const {'skills', 'layout', 'previous'}.contains) ||
        input['skills'] is! int) {
      throw const FormatException('Invalid garden backup fields.');
    }
    final previous = input['previous'];
    return GardenBackup(
      skills: input['skills'] as int,
      layout: GardenLayout.decode(input['layout']),
      previous: previous == null ? null : GardenLayout.decode(previous),
    );
  }

  final int skills;
  final GardenLayout layout;
  final GardenLayout? previous;

  Map<String, Object?> toJson() => {
    'skills': skills,
    'layout': layout.toRows(),
    'previous': previous?.toRows(),
  };
}
