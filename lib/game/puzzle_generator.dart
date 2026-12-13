import 'dart:math';

import 'board_utils.dart';
import 'level_config.dart';
import 'solver.dart';

class Puzzle {
  final int size;
  final List<int?> cells; // null = boş hücre, eksi sayı = çarpan topu
  final List<Move> solution; // başlangıçtan tek hücreye giden garantili yol

  const Puzzle(this.size, this.cells, this.solution);
}

/// Bulmacayı tersten üretir: hedef değerle tek hücreden başlar, hücreleri
/// tekrar tekrar bölüp komşu boş hücreye yerleştirir. İki tür bölme var:
/// - Eşit bölme: 8 → 4 ve 4 (oyunda 4 + 4 = 8)
/// - Çarpan bölmesi: 12 → 4 ve ×3 (oyunda 4 × 3 = 12)
/// Bölmelerin tersi sırayla yapılınca bulmaca çözülür, bu yol da saklanır.
class PuzzleGenerator {
  static Puzzle generate(LevelConfig config) {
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
    int placedMultipliers = 0;

    while (splits.length + 1 < config.cellCount) {
      final remainingSplits = config.cellCount - 1 - splits.length;
      final neededMultipliers = config.multiplierCount - placedMultipliers;

      final equalOptions = <List<int>>[];
      final multiplierOptions = <List<int>>[]; // [hücre, boş komşu, çarpan]
      for (int i = 0; i < cells.length; i++) {
        final value = cells[i];
        if (value == null || value < 0) continue;
        for (final j in orthogonalNeighbors(i, n)) {
          if (cells[j] != null) continue;
          if (value >= 4 && value % 2 == 0) equalOptions.add([i, j]);
          for (final m in config.multipliers) {
            if (value % m == 0 && value ~/ m >= 2) {
              multiplierOptions.add([i, j, m]);
            }
          }
        }
      }

      final useMultiplier = neededMultipliers > 0 &&
          (neededMultipliers >= remainingSplits ||
              rng.nextDouble() < neededMultipliers / remainingSplits);

      if (useMultiplier) {
        if (multiplierOptions.isEmpty) return null;
        final pick = multiplierOptions[rng.nextInt(multiplierOptions.length)];
        final i = pick[0], j = pick[1], m = pick[2];
        final part = cells[i]! ~/ m;
        // Çarpan topu bazen yerinde kalır, bazen komşuya geçer.
        if (rng.nextBool()) {
          cells[i] = part;
          cells[j] = -m;
        } else {
          cells[i] = -m;
          cells[j] = part;
        }
        placedMultipliers++;
        // Tersi: j'deki top/çarpan i'ye sürüklenir, sonuç i'de kalır.
        splits.add(Move(j, i));
      } else {
        if (equalOptions.isEmpty) return null;
        final pick = equalOptions[rng.nextInt(equalOptions.length)];
        final half = cells[pick[0]]! ~/ 2;
        cells[pick[0]] = half;
        cells[pick[1]] = half;
        // Bu bölmenin tersi: yeni hücre (pick[1]) eskisine (pick[0]) birleşir.
        splits.add(Move(pick[1], pick[0]));
      }
    }
    if (placedMultipliers != config.multiplierCount) return null;
    return Puzzle(n, cells, splits.reversed.toList());
  }
}
