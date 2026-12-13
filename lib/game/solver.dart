import 'board_utils.dart';

class Move {
  final int from;
  final int to;

  const Move(this.from, this.to);
}

enum HintStatus { found, noSolution, tooHard }

class Hint {
  final HintStatus status;
  final Move? move;

  const Hint(this.status, [this.move]);
}

/// Mevcut durumdan tek hücreye ulaşan bir yol arar ve ilk hamlesini döndürür.
/// Büyük gridlerde telefonu dondurmasın diye arama sınırı vardır.
class Solver {
  static Hint findHint(List<int?> cells, int size, {int maxNodes = 200000}) {
    final deadStates = <String>{};
    int visited = 0;
    bool aborted = false;

    bool solvable(List<int?> state) {
      if (aborted) return false;
      if (++visited > maxNodes) {
        aborted = true;
        return false;
      }
      final count = state.where((c) => c != null).length;
      if (count <= 1) return true;
      final key = state.join(',');
      if (deadStates.contains(key)) return false;

      for (final move in _moves(state, size)) {
        if (solvable(_apply(state, move))) return true;
        if (aborted) return false;
      }
      deadStates.add(key);
      return false;
    }

    for (final move in _moves(cells, size)) {
      if (solvable(_apply(cells, move))) return Hint(HintStatus.found, move);
      if (aborted) return const Hint(HintStatus.tooHard);
    }
    return const Hint(HintStatus.noSolution);
  }

  static Iterable<Move> _moves(List<int?> state, int size) sync* {
    for (int i = 0; i < state.length; i++) {
      final value = state[i];
      if (value == null) continue;
      for (final j in orthogonalNeighbors(i, size)) {
        if (state[j] == value) yield Move(i, j);
      }
    }
  }

  static List<int?> _apply(List<int?> state, Move move) {
    final next = List<int?>.of(state);
    next[move.to] = state[move.to]! * 2;
    next[move.from] = null;
    return next;
  }
}
