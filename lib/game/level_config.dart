enum Difficulty { easy, medium, hard, expert, legend }

/// Her seviyenin ayarları. Yeni seviye eklemek için listeye satır eklemen yeterli.
class LevelConfig {
  final int level;
  final int size; // grid boyutu (size x size)
  final int cellCount; // başlangıçtaki dolu hücre sayısı
  final int target; // tek kalan hücrenin değeri

  /// Tahtada bulunabilecek çarpan topları (ör. [2, 3] → ×2 ve ×3).
  final List<int> multipliers;

  /// Tahtaya konacak çarpan topu sayısı.
  final int multiplierCount;

  const LevelConfig({
    required this.level,
    required this.size,
    required this.cellCount,
    required this.target,
    this.multipliers = const [],
    this.multiplierCount = 0,
  });

  /// Sabit tohum: aynı seviye herkeste aynı bulmacayı üretir.
  int get seed => level * 7919 + 17;

  /// Zorluk grid boyutuna göre belirlenir.
  Difficulty get difficulty => switch (size) {
        <= 3 => Difficulty.easy,
        4 => Difficulty.medium,
        5 => Difficulty.hard,
        6 => Difficulty.expert,
        _ => Difficulty.legend,
      };

  /// Bölüm sonunda kazanılan yıldız (her bitirişte tam ödül).
  int get reward => switch (difficulty) {
        Difficulty.easy => 100,
        Difficulty.medium => 200,
        Difficulty.hard => 300,
        Difficulty.expert => 500,
        Difficulty.legend => 800,
      };

  /// Yıldız süreleri hücre sayısına göre ölçeklenir.
  int get threeStarSeconds => cellCount * 5;
  int get twoStarSeconds => cellCount * 10;

  int starsFor(Duration elapsed) {
    final seconds = elapsed.inSeconds;
    if (seconds <= threeStarSeconds) return 3;
    if (seconds <= twoStarSeconds) return 2;
    return 1;
  }
}

const List<LevelConfig> levels = [
  // 3x3
  LevelConfig(level: 1, size: 3, cellCount: 4, target: 16),
  LevelConfig(level: 2, size: 3, cellCount: 5, target: 32),
  LevelConfig(level: 3, size: 3, cellCount: 6, target: 32),
  // 4x4
  LevelConfig(level: 4, size: 4, cellCount: 7, target: 64),
  LevelConfig(level: 5, size: 4, cellCount: 8, target: 64),
  LevelConfig(level: 6, size: 4, cellCount: 9, target: 128),
  LevelConfig(level: 7, size: 4, cellCount: 10, target: 128),
  LevelConfig(level: 8, size: 4, cellCount: 11, target: 128),
  // 5x5
  LevelConfig(level: 9, size: 5, cellCount: 11, target: 256),
  LevelConfig(level: 10, size: 5, cellCount: 12, target: 256),
  LevelConfig(level: 11, size: 5, cellCount: 13, target: 256),
  LevelConfig(level: 12, size: 5, cellCount: 14, target: 512),
  LevelConfig(level: 13, size: 5, cellCount: 15, target: 512),
  LevelConfig(level: 14, size: 5, cellCount: 16, target: 512),
  // 6x6
  LevelConfig(level: 15, size: 6, cellCount: 16, target: 1024),
  LevelConfig(level: 16, size: 6, cellCount: 17, target: 1024),
  LevelConfig(level: 17, size: 6, cellCount: 18, target: 1024),
  LevelConfig(level: 18, size: 6, cellCount: 19, target: 2048),
  LevelConfig(level: 19, size: 6, cellCount: 20, target: 2048),
  LevelConfig(level: 20, size: 6, cellCount: 21, target: 2048),
  // 6x6 (devam)
  LevelConfig(level: 21, size: 6, cellCount: 22, target: 2048),
  LevelConfig(level: 22, size: 6, cellCount: 22, target: 4096),
  LevelConfig(level: 23, size: 6, cellCount: 23, target: 2048),
  LevelConfig(level: 24, size: 6, cellCount: 23, target: 4096),
  LevelConfig(level: 25, size: 6, cellCount: 24, target: 4096),
  LevelConfig(level: 26, size: 6, cellCount: 24, target: 4096),
  LevelConfig(level: 27, size: 6, cellCount: 25, target: 4096),
  LevelConfig(level: 28, size: 6, cellCount: 25, target: 4096),
  LevelConfig(level: 29, size: 6, cellCount: 26, target: 4096),
  LevelConfig(level: 30, size: 6, cellCount: 26, target: 4096),
  // 7x7 Efsane
  LevelConfig(level: 31, size: 7, cellCount: 24, target: 4096),
  LevelConfig(level: 32, size: 7, cellCount: 25, target: 4096),
  LevelConfig(level: 33, size: 7, cellCount: 25, target: 4096),
  LevelConfig(level: 34, size: 7, cellCount: 26, target: 4096),
  LevelConfig(level: 35, size: 7, cellCount: 26, target: 8192),
  LevelConfig(level: 36, size: 7, cellCount: 27, target: 8192),
  LevelConfig(level: 37, size: 7, cellCount: 27, target: 8192),
  LevelConfig(level: 38, size: 7, cellCount: 28, target: 8192),
  LevelConfig(level: 39, size: 7, cellCount: 28, target: 8192),
  LevelConfig(level: 40, size: 7, cellCount: 29, target: 8192),
  LevelConfig(level: 41, size: 7, cellCount: 29, target: 8192),
  LevelConfig(level: 42, size: 7, cellCount: 30, target: 8192),
  LevelConfig(level: 43, size: 7, cellCount: 30, target: 8192),
  LevelConfig(level: 44, size: 7, cellCount: 31, target: 8192),
  LevelConfig(level: 45, size: 7, cellCount: 31, target: 8192),
  LevelConfig(level: 46, size: 7, cellCount: 32, target: 8192),
  LevelConfig(level: 47, size: 7, cellCount: 32, target: 8192),
  LevelConfig(level: 48, size: 7, cellCount: 33, target: 8192),
  LevelConfig(level: 49, size: 7, cellCount: 33, target: 8192),
  LevelConfig(level: 50, size: 7, cellCount: 34, target: 8192),
  // 5x5 Çarpma başlıyor: ×2
  LevelConfig(level: 51, size: 5, cellCount: 13, target: 1024, multipliers: [2], multiplierCount: 1),
  LevelConfig(level: 52, size: 5, cellCount: 13, target: 1024, multipliers: [2], multiplierCount: 1),
  LevelConfig(level: 53, size: 5, cellCount: 13, target: 1024, multipliers: [2], multiplierCount: 1),
  LevelConfig(level: 54, size: 5, cellCount: 14, target: 1024, multipliers: [2], multiplierCount: 1),
  LevelConfig(level: 55, size: 5, cellCount: 14, target: 1024, multipliers: [2], multiplierCount: 1),
  LevelConfig(level: 56, size: 5, cellCount: 14, target: 2048, multipliers: [2], multiplierCount: 2),
  LevelConfig(level: 57, size: 5, cellCount: 15, target: 2048, multipliers: [2], multiplierCount: 2),
  LevelConfig(level: 58, size: 5, cellCount: 15, target: 2048, multipliers: [2], multiplierCount: 2),
  LevelConfig(level: 59, size: 5, cellCount: 15, target: 2048, multipliers: [2], multiplierCount: 2),
  LevelConfig(level: 60, size: 5, cellCount: 16, target: 2048, multipliers: [2], multiplierCount: 2),
  // 6x6 ×2 ve ×3
  LevelConfig(level: 61, size: 6, cellCount: 18, target: 3072, multipliers: [2, 3], multiplierCount: 2),
  LevelConfig(level: 62, size: 6, cellCount: 18, target: 6144, multipliers: [2, 3], multiplierCount: 2),
  LevelConfig(level: 63, size: 6, cellCount: 18, target: 3072, multipliers: [2, 3], multiplierCount: 2),
  LevelConfig(level: 64, size: 6, cellCount: 19, target: 6144, multipliers: [2, 3], multiplierCount: 2),
  LevelConfig(level: 65, size: 6, cellCount: 19, target: 3072, multipliers: [2, 3], multiplierCount: 2),
  LevelConfig(level: 66, size: 6, cellCount: 19, target: 6144, multipliers: [2, 3], multiplierCount: 2),
  LevelConfig(level: 67, size: 6, cellCount: 20, target: 3072, multipliers: [2, 3], multiplierCount: 2),
  LevelConfig(level: 68, size: 6, cellCount: 20, target: 6144, multipliers: [2, 3], multiplierCount: 2),
  LevelConfig(level: 69, size: 6, cellCount: 20, target: 3072, multipliers: [2, 3], multiplierCount: 3),
  LevelConfig(level: 70, size: 6, cellCount: 21, target: 6144, multipliers: [2, 3], multiplierCount: 3),
  LevelConfig(level: 71, size: 6, cellCount: 21, target: 3072, multipliers: [2, 3], multiplierCount: 3),
  LevelConfig(level: 72, size: 6, cellCount: 21, target: 6144, multipliers: [2, 3], multiplierCount: 3),
  LevelConfig(level: 73, size: 6, cellCount: 22, target: 3072, multipliers: [2, 3], multiplierCount: 3),
  LevelConfig(level: 74, size: 6, cellCount: 22, target: 6144, multipliers: [2, 3], multiplierCount: 3),
  LevelConfig(level: 75, size: 6, cellCount: 22, target: 3072, multipliers: [2, 3], multiplierCount: 3),
  // 7x7 Efsane: ×2, ×3 ve ×4
  LevelConfig(level: 76, size: 7, cellCount: 25, target: 6144, multipliers: [2, 3, 4], multiplierCount: 3),
  LevelConfig(level: 77, size: 7, cellCount: 25, target: 12288, multipliers: [2, 3, 4], multiplierCount: 3),
  LevelConfig(level: 78, size: 7, cellCount: 25, target: 6144, multipliers: [2, 3, 4], multiplierCount: 3),
  LevelConfig(level: 79, size: 7, cellCount: 26, target: 12288, multipliers: [2, 3, 4], multiplierCount: 3),
  LevelConfig(level: 80, size: 7, cellCount: 26, target: 6144, multipliers: [2, 3, 4], multiplierCount: 3),
  LevelConfig(level: 81, size: 7, cellCount: 26, target: 12288, multipliers: [2, 3, 4], multiplierCount: 3),
  LevelConfig(level: 82, size: 7, cellCount: 27, target: 6144, multipliers: [2, 3, 4], multiplierCount: 3),
  LevelConfig(level: 83, size: 7, cellCount: 27, target: 12288, multipliers: [2, 3, 4], multiplierCount: 3),
  LevelConfig(level: 84, size: 7, cellCount: 27, target: 6144, multipliers: [2, 3, 4], multiplierCount: 3),
  LevelConfig(level: 85, size: 7, cellCount: 28, target: 12288, multipliers: [2, 3, 4], multiplierCount: 4),
  LevelConfig(level: 86, size: 7, cellCount: 28, target: 6144, multipliers: [2, 3, 4], multiplierCount: 4),
  LevelConfig(level: 87, size: 7, cellCount: 28, target: 12288, multipliers: [2, 3, 4], multiplierCount: 4),
  LevelConfig(level: 88, size: 7, cellCount: 29, target: 6144, multipliers: [2, 3, 4], multiplierCount: 4),
  LevelConfig(level: 89, size: 7, cellCount: 29, target: 12288, multipliers: [2, 3, 4], multiplierCount: 4),
  LevelConfig(level: 90, size: 7, cellCount: 29, target: 6144, multipliers: [2, 3, 4], multiplierCount: 4),
  LevelConfig(level: 91, size: 7, cellCount: 30, target: 12288, multipliers: [2, 3, 4], multiplierCount: 4),
  LevelConfig(level: 92, size: 7, cellCount: 30, target: 6144, multipliers: [2, 3, 4], multiplierCount: 4),
  LevelConfig(level: 93, size: 7, cellCount: 30, target: 12288, multipliers: [2, 3, 4], multiplierCount: 4),
  LevelConfig(level: 94, size: 7, cellCount: 31, target: 6144, multipliers: [2, 3, 4], multiplierCount: 5),
  LevelConfig(level: 95, size: 7, cellCount: 31, target: 12288, multipliers: [2, 3, 4], multiplierCount: 5),
  LevelConfig(level: 96, size: 7, cellCount: 31, target: 6144, multipliers: [2, 3, 4], multiplierCount: 5),
  LevelConfig(level: 97, size: 7, cellCount: 32, target: 12288, multipliers: [2, 3, 4], multiplierCount: 5),
  LevelConfig(level: 98, size: 7, cellCount: 32, target: 6144, multipliers: [2, 3, 4], multiplierCount: 5),
  LevelConfig(level: 99, size: 7, cellCount: 32, target: 12288, multipliers: [2, 3, 4], multiplierCount: 5),
  LevelConfig(level: 100, size: 7, cellCount: 33, target: 6144, multipliers: [2, 3, 4], multiplierCount: 5),
];
