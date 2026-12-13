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

/// Arama sonucu: bulunduysa çözüme giden tüm hamleler.
class SolveResult {
  final HintStatus status;
  final List<Move> path;

  const SolveResult(this.status, [this.path = const []]);
}

/// Mevcut durumdan tek hücreye ulaşan bir yol arar.
/// Çıkmaz olduğu kesin durumları erkenden eleyerek aramayı hızlandırır.
/// Büyük gridlerde telefonu dondurmasın diye arama sınırı vardır.
class Solver {
  static Hint findHint(List<int?> cells, int size, {int maxNodes = 200000}) {
    final result = solve(cells, size, maxNodes: maxNodes);
    if (result.status == HintStatus.found && result.path.isNotEmpty) {
      return Hint(HintStatus.found, result.path.first);
    }
    if (result.status == HintStatus.found) {
      return const Hint(HintStatus.noSolution); // zaten tek hücre kalmış
    }
    return Hint(result.status);
  }

  static SolveResult solve(List<int?> cells, int size,
      {int maxNodes = 200000}) {
    final deadStates = <String>{};
    final path = <Move>[];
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
      if (isDead(state, size)) {
        deadStates.add(key);
        return false;
      }

      for (final move in moves(state, size)) {
        path.add(move);
        if (solvable(apply(state, move))) return true;
        path.removeLast();
        if (aborted) return false;
      }
      deadStates.add(key);
      return false;
    }

    if (cells.where((c) => c != null).length <= 1) {
      return const SolveResult(HintStatus.found);
    }
    if (solvable(cells)) return SolveResult(HintStatus.found, List.of(path));
    return SolveResult(
        aborted ? HintStatus.tooHard : HintStatus.noSolution);
  }

  static Iterable<Move> moves(List<int?> state, int size) sync* {
    for (int i = 0; i < state.length; i++) {
      if (state[i] == null) continue;
      for (final j in orthogonalNeighbors(i, size)) {
        if (mergeResult(state[i], state[j]) != null) yield Move(i, j);
      }
    }
  }

  static List<int?> apply(List<int?> state, Move move) {
    final next = List<int?>.of(state);
    next[move.to] = mergeResult(state[move.from], state[move.to]);
    next[move.from] = null;
    return next;
  }

  /// Bu durumdan çözüme gidilemeyeceği kesinse true.
  /// Toplar hiç yer değiştirmez ve sayılar sadece büyür; buna dayanan
  /// üç kontrol yapılır.
  static bool isDead(List<int?> state, int size) {
    final occupied = <int>[];
    for (int i = 0; i < state.length; i++) {
      if (state[i] != null) occupied.add(i);
    }
    if (occupied.length <= 1) return false;

    // 1) Dolu hücreler kopuk iki gruba ayrıldıysa bir daha birleşemezler.
    final seen = <int>{occupied.first};
    final stack = <int>[occupied.first];
    while (stack.isNotEmpty) {
      final i = stack.removeLast();
      for (final j in orthogonalNeighbors(i, size)) {
        if (state[j] != null && seen.add(j)) stack.add(j);
      }
    }
    if (seen.length != occupied.length) return true;

    // 2) Hiçbir komşusuyla asla birleşemeyecek top var mı?
    //    (Komşu sayı daha büyükse bir daha ona eşit olamaz.)
    for (final i in occupied) {
      final v = state[i]!;
      var ok = false;
      for (final j in orthogonalNeighbors(i, size)) {
        final u = state[j];
        if (u == null) continue;
        if (v < 0 ? u > 0 : (u < 0 || u <= v)) {
          ok = true;
          break;
        }
      }
      if (!ok) return true;
    }

    // 3) Tahtada yeniden üretilemeyecek bir sayı varsa, o sayıdaki her top
    //    ya komşu bir eşiyle ya da komşu bir çarpan topuyla eşleşmeli.
    final values = <int>{};
    var hasTimes3 = false;
    for (final i in occupied) {
      final v = state[i]!;
      if (v > 0) values.add(v);
      if (v == -3) hasTimes3 = true;
    }
    bool smooth(int q) {
      while (q % 2 == 0) {
        q ~/= 2;
      }
      if (hasTimes3) {
        while (q % 3 == 0) {
          q ~/= 3;
        }
      }
      return q == 1;
    }

    for (final v in values) {
      final fed = values.any((u) => u < v && v % u == 0 && smooth(v ~/ u));
      if (fed) continue;
      final group = [for (final i in occupied) if (state[i] == v) i];
      if (!_canPairAll(state, size, v, group)) return true;
    }
    return false;
  }

  /// Grid satranç tahtası gibi iki renge ayrılır; her renk tarafı için
  /// eşleşme aranır (ikisi de varsa ikisini birden kapsayan eşleşme de vardır).
  static bool _canPairAll(List<int?> state, int size, int v, List<int> group) {
    for (int side = 0; side < 2; side++) {
      final match = <int, int>{};

      bool augment(int i, Set<int> visited) {
        for (final j in orthogonalNeighbors(i, size)) {
          final x = state[j];
          if (x == null || !(x == v || x < 0)) continue;
          if (!visited.add(j)) continue;
          final owner = match[j];
          if (owner == null || augment(owner, visited)) {
            match[j] = i;
            return true;
          }
        }
        return false;
      }

      for (final i in group) {
        if ((i ~/ size + i % size) % 2 != side) continue;
        if (!augment(i, <int>{})) return false;
      }
    }
    return true;
  }
}
