import 'dart:math';

import 'board_utils.dart';
import 'level_config.dart';
import 'solver.dart';

class Puzzle {
  final int size;
  final List<int?> cells; // null = boş hücre
  final List<Move> solution; // başlangıçtan tek hücreye giden garantili yol

  const Puzzle(this.size, this.cells, this.solution);
}

/// Bulmacayı tersten üretir: hedef değerle tek hücreden başlar, hücreleri
/// tekrar tekrar iki eşit parçaya bölüp komşu boş hücreye yerleştirir.
/// Bölmelerin tersi sırayla yapılınca bulmaca çözülür, bu yol da saklanır.
class PuzzleGenerator {
  static Puzzle generate(LevelConfig config) {
    assert(config.cellCount <= config.target ~/ 2,
        'Hedef değer bu kadar hücreye bölünemez');
    for (int attempt = 0; attempt < 2000; attempt++) {
      final rng = Random(config.seed + attempt * 31);
      final puzzle = _tryGenerate(config, rng);
      if (puzzle != null) return puzzle;
    }
    throw StateError('Seviye ${config.level} üretilemedi');
  }

  static Puzzle? _tryGenerate(LevelConfig config, Random rng) {
    final n = config.size;
    final cells = List<int?>.filled(n * n, null);
    cells[rng.nextInt(n * n)] = config.target;
    final splits = <Move>[];

    while (splits.length + 1 < config.cellCount) {
      final options = <List<int>>[];
      for (int i = 0; i < cells.length; i++) {
        final value = cells[i];
        if (value == null || value < 4) continue;
        for (final j in orthogonalNeighbors(i, n)) {
          if (cells[j] == null) options.add([i, j]);
        }
      }
      if (options.isEmpty) return null;

      final pick = options[rng.nextInt(options.length)];
      final half = cells[pick[0]]! ~/ 2;
      cells[pick[0]] = half;
      cells[pick[1]] = half;
      // Bu bölmenin tersi: yeni hücre (pick[1]) eskisine (pick[0]) birleşir.
      splits.add(Move(pick[1], pick[0]));
    }
    return Puzzle(n, cells, splits.reversed.toList());
  }
}
