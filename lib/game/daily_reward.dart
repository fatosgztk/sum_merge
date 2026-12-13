import 'dart:math';

import 'progress_store.dart';
import 'wallet.dart';

/// Her gün bir kez alınabilen ödül. Üst üste girilen günler seriyi artırır.
class DailyReward {
  final int streak;
  final int amount;

  const DailyReward(this.streak, this.amount);

  /// 1. gün 50, her gün +25, en fazla 200 yıldız.
  static int amountFor(int streak) => min(50 + 25 * (streak - 1), 200);

  /// Bugünün ödülü henüz alınmadıysa döndürür, alındıysa null.
  static Future<DailyReward?> check() async {
    final (last, streak) = await ProgressStore.loadDaily();
    final now = DateTime.now();
    final today = _dayKey(now);
    if (last == today) return null;
    final yesterday = _dayKey(now.subtract(const Duration(days: 1)));
    final newStreak = last == yesterday ? streak + 1 : 1;
    return DailyReward(newStreak, amountFor(newStreak));
  }

  Future<void> claim() async {
    await ProgressStore.saveDaily(_dayKey(DateTime.now()), streak);
    Wallet.instance.add(amount);
  }

  static String _dayKey(DateTime d) => '${d.year}-${d.month}-${d.day}';
}
