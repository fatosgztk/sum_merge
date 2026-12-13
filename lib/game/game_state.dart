import 'dart:isolate';

import 'board_utils.dart';
import 'solver.dart';

/// İpucu aramasının sonucu. [rewindSteps] > 0 ise önce o kadar hamle
/// geri alınmalı, ipucu geri alınmış duruma göredir.
class HintResult {
  final Hint hint;
  final int rewindSteps;
  final List<List<int?>> learnedStates;
  final List<Move> learnedMoves;

  const HintResult(
    this.hint, {
    this.rewindSteps = 0,
    this.learnedStates = const [],
    this.learnedMoves = const [],
  });
}

class GameState {
  final int size;
  final List<int?> _initial;
  final List<int?> cells;
  final List<List<int?>> _history = []; // her hamleden önceki durum
  final List<Move> _moves = []; // oyuncunun yaptığı hamleler

  /// Bulmacanın üretilirken bilinen çözümü (birleşme ağacı).
  final List<Move> _solution;

  /// _solution[k] yapılmadan hemen önceki durum.
  final List<List<int?>> _solutionStates;

  /// Çözümü kesin bilinen durumlar için sıradaki hamle.
  /// Arama yeni bir yol bulunca buraya eklenir, tekrar aranmaz.
  final Map<String, Move> _knownPath;

  GameState(this.size, List<int?> initial, List<Move> solution)
      : _initial = List<int?>.unmodifiable(initial),
        cells = List<int?>.of(initial),
        _solution = List<Move>.unmodifiable(solution),
        _solutionStates = _statesOf(initial, solution),
        _knownPath = _buildPath(initial, solution);

  static List<List<int?>> _statesOf(List<int?> initial, List<Move> solution) {
    final states = <List<int?>>[];
    var state = List<int?>.of(initial);
    for (final move in solution) {
      states.add(state);
      state = Solver.apply(state, move);
    }
    return states;
  }

  static Map<String, Move> _buildPath(List<int?> initial, List<Move> solution) {
    final path = <String, Move>{};
    var state = List<int?>.of(initial);
    for (final move in solution) {
      path[state.join(',')] = move;
      state = Solver.apply(state, move);
    }
    return path;
  }

  int get remaining => cells.where((c) => c != null).length;
  bool get isWon => remaining == 1;
  bool get canUndo => _history.isNotEmpty;

  bool canMerge(int from, int to) {
    if (from == to) return false;
    if (mergeResult(cells[from], cells[to]) == null) return false;
    return areAdjacent(from, to, size);
  }

  /// Sürüklenen hücre (from) hedefe (to) birleşir, from boşalır.
  bool merge(int from, int to) {
    if (!canMerge(from, to)) return false;
    _history.add(List<int?>.of(cells));
    _moves.add(Move(from, to));
    cells[to] = mergeResult(cells[from], cells[to]);
    cells[from] = null;
    return true;
  }

  void undo() {
    if (_history.isEmpty) return;
    _moves.removeLast();
    _restore(_history.removeLast());
  }

  void reset() {
    _history.clear();
    _moves.clear();
    _restore(_initial);
  }

  /// Anında bulunabilen ipucu (arama yapmadan). Yoksa null.
  Move? quickHint() {
    final known = _knownPath[cells.join(',')];
    if (known != null) return known;
    final tree = _replayTree(_moves.length);
    if (tree.prefix == _moves.length) return tree.next;
    return null;
  }

  /// Senkron ipucu (eğitim ekranı gibi küçük kullanımlar için).
  Hint findHint() {
    final quick = quickHint();
    if (quick != null) return Hint(HintStatus.found, quick);
    return Solver.findHint(cells, size, maxNodes: 50000);
  }

  /// Güçlü ipucu: önce anında yollar, sonra arka planda derin arama.
  /// Arama sonuç vermezse, çözümü kesin olan son duruma geri sarmayı önerir.
  Future<HintResult> findHintAsync({int maxNodes = 1500000}) async {
    final quick = quickHint();
    if (quick != null) return HintResult(Hint(HintStatus.found, quick));

    final tree = _replayTree(_moves.length);
    final rewindSteps = _moves.length - tree.prefix;
    final cellsCopy = List<int?>.of(cells);
    final boardSize = size;

    final result = await _solveInBackground(cellsCopy, boardSize, maxNodes);

    if (result.status == HintStatus.found && result.path.isNotEmpty) {
      // Bulunan yolu öğren: sonraki ipuçları anında gelsin.
      final states = <List<int?>>[];
      var state = cellsCopy;
      for (final move in result.path) {
        states.add(state);
        state = Solver.apply(state, move);
      }
      return HintResult(
        Hint(HintStatus.found, result.path.first),
        learnedStates: states,
        learnedMoves: result.path,
      );
    }

    // Bu durumdan yol bulunamadı: çözümü kesin olan son duruma dönülür.
    final rewound = _replayTree(tree.prefix);
    if (rewindSteps > 0 && rewound.next != null) {
      return HintResult(
        Hint(result.status, rewound.next),
        rewindSteps: rewindSteps,
      );
    }
    return HintResult(Hint(result.status));
  }

  /// Ağır aramayı ayrı bir iş parçacığında yapar, oyun donmaz.
  static Future<SolveResult> _solveInBackground(
          List<int?> cells, int size, int maxNodes) =>
      Isolate.run(() => Solver.solve(cells, size, maxNodes: maxNodes));

  /// Arama sonucunu tahtaya uygular (gerekirse geri sarar, yolu öğrenir).
  /// Sonuç bu sırada geçersizleştiyse false döner.
  bool applyHintResult(HintResult result, String boardKeyWhenAsked) {
    if (cells.join(',') != boardKeyWhenAsked) return false;
    for (int i = 0; i < result.learnedMoves.length; i++) {
      _knownPath[result.learnedStates[i].join(',')] = result.learnedMoves[i];
    }
    if (result.rewindSteps > 0) {
      final target = _history.length - result.rewindSteps;
      final snapshot = _history[target];
      _history.removeRange(target, _history.length);
      _moves.removeRange(target, _moves.length);
      _restore(snapshot);
    }
    return true;
  }

  String get boardKey => cells.join(',');

  /// Oyuncunun ilk [count] hamlesini bilinen çözüm ağacıyla karşılaştırır.
  /// Çözümdeki birleşmeler farklı sırada yapılsa da yol geçerli kalır;
  /// bu yüzden sadece sıra değil, birleşmenin kendisi aranır.
  _TreeReplay _replayTree(int count) {
    final state = List<int?>.of(_initial);
    final used = List<bool>.filled(_solution.length, false);

    int? findReady(Move? wanted) {
      for (int k = 0; k < _solution.length; k++) {
        if (used[k]) continue;
        final s = _solution[k];
        if (wanted != null && (s.from != wanted.from || s.to != wanted.to)) {
          continue;
        }
        final before = _solutionStates[k];
        if (state[s.from] == before[s.from] && state[s.to] == before[s.to]) {
          return k;
        }
      }
      return null;
    }

    for (int m = 0; m < count; m++) {
      final k = findReady(_moves[m]);
      if (k == null) return _TreeReplay(m, null);
      used[k] = true;
      final move = _moves[m];
      state[move.to] = mergeResult(state[move.from], state[move.to]);
      state[move.from] = null;
    }
    final next = findReady(null);
    return _TreeReplay(count, next == null ? null : _solution[next]);
  }

  void _restore(List<int?> snapshot) {
    for (int i = 0; i < cells.length; i++) {
      cells[i] = snapshot[i];
    }
  }
}

class _TreeReplay {
  /// Çözüm ağacına uyan ilk hamle sayısı.
  final int prefix;

  /// Ağaca uyan durumda yapılabilecek sıradaki hamle.
  final Move? next;

  const _TreeReplay(this.prefix, this.next);
}
