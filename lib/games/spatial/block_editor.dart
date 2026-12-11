enum BlockCellState { placed, covered, open, unsupported }

/// Layer-by-layer editing of a supported block model on a square base.
///
/// A block can be placed only on the base or on a block below, and removed
/// only when nothing rests on it, so the model is always a stack height map.
final class BlockEditor {
  BlockEditor(this.side, this.layers)
    : _history = [List.filled(side * side, 0)];

  static const undoAction = 'u';
  static const clearAction = 'c';
  static const _cellBase = 0x0A00;
  static String layerAction(int layer) => '$layer';
  static String cellAction(int index) => String.fromCharCode(_cellBase + index);

  final int side;
  final int layers;
  final List<List<int>> _history;
  var _layer = 1;

  List<int> get heights => List.unmodifiable(_history.last);
  int get layer => _layer;

  BlockCellState cell(int index) {
    final height = _history.last[index];
    if (height == layer) return BlockCellState.placed;
    if (height > layer) return BlockCellState.covered;
    return height == layer - 1
        ? BlockCellState.open
        : BlockCellState.unsupported;
  }

  bool canEdit(String action) {
    if (action.length != 1) return false;
    switch (action) {
      case undoAction:
        return _history.length > 1;
      case clearAction:
        return _history.last.any((height) => height > 0);
    }
    final number = int.tryParse(action);
    if (number != null) {
      return number >= 1 && number <= layers && number != layer;
    }
    final index = action.codeUnitAt(0) - _cellBase;
    if (index < 0 || index >= side * side) return false;
    final state = cell(index);
    return state == BlockCellState.placed || state == BlockCellState.open;
  }

  /// Applies an action already accepted by [canEdit].
  void edit(String action) {
    switch (action) {
      case undoAction:
        _history.removeLast();
      case clearAction:
        _history.add(List.filled(side * side, 0));
      default:
        final number = int.tryParse(action);
        if (number != null) {
          _layer = number;
        } else {
          final index = action.codeUnitAt(0) - _cellBase;
          final next = [..._history.last];
          next[index] = cell(index) == BlockCellState.placed
              ? layer - 1
              : layer;
          _history.add(next);
        }
    }
  }
}
