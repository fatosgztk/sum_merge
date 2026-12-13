import 'board_utils.dart';
import 'solver.dart';

class GameState {
  final int size;
  final List<int?> _initial;
  final List<int?> cells;
  final List<List<int?>> _history = [];

  /// Garantili çözüm yolundaki her durum için sıradaki hamle.
  final Map<String, Move> _knownPath;

  GameState(this.size, List<int?> initial, List<Move> solution)
      : _initial = List<int?>.unmodifiable(initial),
        cells = List<int?>.of(initial),
        _knownPath = _buildPath(initial, solution);

  static Map<String, Move> _buildPath(List<int?> initial, List<Move> solution) {
    final path = <String, Move>{};
    final state = List<int?>.of(initial);
    for (final move in solution) {
      path[state.join(',')] = move;
      state[move.to] = state[move.to]! * 2;
      state[move.from] = null;
    }
    return path;
  }

  int get remaining => cells.where((c) => c != null).length;
  bool get isWon => remaining == 1;
  bool get canUndo => _history.isNotEmpty;

  bool canMerge(int from, int to) {
    if (from == to) return false;
    final a = cells[from];
    final b = cells[to];
    if (a == null || b == null || a != b) return false;
    return areAdjacent(from, to, size);
  }

  /// Sürüklenen hücre (from) hedefe (to) birleşir, from boşalır.
  bool merge(int from, int to) {
    if (!canMerge(from, to)) return false;
    _history.add(List<int?>.of(cells));
    cells[to] = cells[to]! * 2;
    cells[from] = null;
    return true;
  }

  void undo() {
    if (_history.isEmpty) return;
    _restore(_history.removeLast());
  }

  void reset() {
    _history.clear();
    _restore(_initial);
  }

  /// Önce bilinen çözüm yoluna bakar (anında), değilse arama yapar.
  Hint findHint() {
    final known = _knownPath[cells.join(',')];
    if (known != null) return Hint(HintStatus.found, known);
    return Solver.findHint(cells, size, maxNodes: 100000);
  }

  /// Çıkmazdaysa, hâlâ çözümü olan en son duruma geri sarar.
  /// Geri alınan hamle sayısını döndürür.
  int rewindToSolvable() {
    int steps = 0;
    while (_history.isNotEmpty && !_isSolvable(cells)) {
      _restore(_history.removeLast());
      steps++;
    }
    return steps;
  }

  bool _isSolvable(List<int?> state) {
    if (state.where((c) => c != null).length <= 1) return true;
    if (_knownPath.containsKey(state.join(','))) return true;
    final status = Solver.findHint(state, size, maxNodes: 30000).status;
    // "tooHard" durumunda emin olamayız; orada durup ipucunu deneriz.
    return status != HintStatus.noSolution;
  }

  void _restore(List<int?> snapshot) {
    for (int i = 0; i < cells.length; i++) {
      cells[i] = snapshot[i];
    }
  }
}
