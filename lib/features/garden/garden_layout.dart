enum GardenDecor {
  fern(2, 0),
  stone(3, 0),
  flowers(2, 1),
  pond(1, 3);

  const GardenDecor(this.inventory, this.skillsRequired);

  final int inventory;
  final int skillsRequired;
}

typedef GardenPosition = ({int row, int column});

typedef GardenPlacement = ({
  GardenDecor decor,
  GardenPosition anchor,
  bool turned,
});

enum GardenEditError { outOfBounds, occupied, unavailable, empty }

final class GardenLayout {
  GardenLayout(Iterable<GardenPlacement> placements)
    : placements = List.unmodifiable(placements) {
    final tally = <GardenDecor, int>{};
    final occupied = <GardenPosition>{};
    for (final placement in this.placements) {
      final decor = placement.decor;
      final used = (tally[decor] ?? 0) + 1;
      tally[decor] = used;
      if (used > decor.inventory ||
          (placement.turned && decor != GardenDecor.pond) ||
          footprint(
            placement,
          ).any((cell) => !contains(cell) || !occupied.add(cell))) {
        throw const FormatException('Invalid garden layout.');
      }
    }
  }

  static const rows = 5;
  static const columns = 6;

  final List<GardenPlacement> placements;

  static bool contains(GardenPosition cell) =>
      cell.row >= 0 &&
      cell.row < rows &&
      cell.column >= 0 &&
      cell.column < columns;

  static Iterable<GardenPosition> footprint(GardenPlacement placement) sync* {
    final position = placement.anchor;
    yield position;
    if (placement.decor == GardenDecor.pond) {
      yield placement.turned
          ? (row: position.row + 1, column: position.column)
          : (row: position.row, column: position.column + 1);
    }
  }

  GardenPlacement? at(GardenPosition position) => placements
      .where((item) => footprint(item).contains(position))
      .firstOrNull;

  int available(GardenDecor decor, int unlockedSkills) {
    if (unlockedSkills < decor.skillsRequired) return 0;
    return decor.inventory -
        placements.where((item) => item.decor == decor).length;
  }

  ({GardenLayout? layout, GardenEditError? error}) place(
    GardenPlacement placement, {
    required int unlockedSkills,
    GardenPosition? replace,
  }) {
    final previous = replace == null ? null : at(replace);
    if (replace != null && previous == null) {
      return (layout: null, error: GardenEditError.empty);
    }
    if ((previous == null && available(placement.decor, unlockedSkills) == 0) ||
        (previous != null && previous.decor != placement.decor)) {
      return (layout: null, error: GardenEditError.unavailable);
    }
    final remaining = placements.where((item) => item != previous);
    final covered = footprint(placement).toSet();
    if (!covered.every(contains)) {
      return (layout: null, error: GardenEditError.outOfBounds);
    }
    if (remaining.any((item) => footprint(item).any(covered.contains))) {
      return (layout: null, error: GardenEditError.occupied);
    }
    return (layout: GardenLayout([...remaining, placement]), error: null);
  }

  GardenLayout? remove(GardenPosition position) {
    final existing = at(position);
    if (existing == null) return null;
    return GardenLayout(placements.where((item) => item != existing));
  }

  List<List<Object>> toRows() => [
    for (final item in placements)
      [item.decor.name, item.anchor.row, item.anchor.column, item.turned],
  ];

  factory GardenLayout.decode(Object? input) {
    if (input is! List || input.length > 8) {
      throw const FormatException('Invalid garden items.');
    }
    return GardenLayout(
      input.map((entry) {
        if (entry case [
          final String name,
          final int row,
          final int column,
          final bool turned,
        ]) {
          final decor = GardenDecor.values
              .where((item) => item.name == name)
              .firstOrNull;
          if (decor != null) {
            return (
              decor: decor,
              anchor: (row: row, column: column),
              turned: turned,
            );
          }
        }
        throw const FormatException('Invalid garden item.');
      }),
    );
  }
}
