import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// İlerlemeyi telefonda kalıcı olarak saklar: seviye yıldızları,
/// yıldız bakiyesi, en iyi süreler ve günlük ödül bilgisi.
class ProgressStore {
  static const _starsKey = 'level_stars_v1';
  static const _coinsKey = 'coins_v1';
  static const _bestKey = 'best_times_v1';
  static const _dailyLastKey = 'daily_last';
  static const _dailyStreakKey = 'daily_streak';

  static Future<Map<int, int>> loadStars() => _loadIntMap(_starsKey);
  static Future<void> saveStars(Map<int, int> stars) =>
      _saveIntMap(_starsKey, stars);

  /// Seviye -> en iyi süre (saniye).
  static Future<Map<int, int>> loadBestTimes() => _loadIntMap(_bestKey);
  static Future<void> saveBestTimes(Map<int, int> times) =>
      _saveIntMap(_bestKey, times);

  static Future<int> loadCoins(int defaultValue) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(_coinsKey) ?? defaultValue;
    } catch (_) {
      return defaultValue;
    }
  }

  static Future<void> saveCoins(int coins) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_coinsKey, coins);
    } catch (_) {}
  }

  /// (son alınan gün, seri gün sayısı)
  static Future<(String?, int)> loadDaily() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return (
        prefs.getString(_dailyLastKey),
        prefs.getInt(_dailyStreakKey) ?? 0,
      );
    } catch (_) {
      return (null, 0);
    }
  }

  static Future<void> saveDaily(String day, int streak) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_dailyLastKey, day);
      await prefs.setInt(_dailyStreakKey, streak);
    } catch (_) {}
  }

  /// Yıldızları, bakiyeyi ve rekorları siler (günlük ödül bilgisi kalır).
  static Future<void> resetProgress() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_starsKey);
      await prefs.remove(_coinsKey);
      await prefs.remove(_bestKey);
    } catch (_) {}
  }

  static Future<Map<int, int>> _loadIntMap(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (raw == null) return {};
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (k, v) => MapEntry(int.parse(k), (v as num).toInt()),
      );
    } catch (_) {
      return {};
    }
  }

  static Future<void> _saveIntMap(String key, Map<int, int> map) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        key,
        jsonEncode(map.map((k, v) => MapEntry('$k', v))),
      );
    } catch (_) {}
  }
}
