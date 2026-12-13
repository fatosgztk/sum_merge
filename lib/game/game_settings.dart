import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Ses ve titreşim ayarları (kalıcı).
class GameSettings extends ChangeNotifier {
  GameSettings._();
  static final GameSettings instance = GameSettings._();

  static const _soundKey = 'sound_on';
  static const _hapticsKey = 'haptics_on';

  bool _soundOn = true;
  bool _hapticsOn = true;
  bool _loaded = false;

  bool get soundOn => _soundOn;
  bool get hapticsOn => _hapticsOn;

  Future<void> load() async {
    if (_loaded) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      _soundOn = prefs.getBool(_soundKey) ?? true;
      _hapticsOn = prefs.getBool(_hapticsKey) ?? true;
    } catch (_) {}
    _loaded = true;
    notifyListeners();
  }

  void setSound(bool value) {
    _soundOn = value;
    notifyListeners();
    _save(_soundKey, value);
  }

  void setHaptics(bool value) {
    _hapticsOn = value;
    notifyListeners();
    _save(_hapticsKey, value);
  }

  Future<void> _save(String key, bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(key, value);
    } catch (_) {}
  }
}

/// Titreşim kapalıysa hiçbir şey yapmayan kısayollar.
class Haptics {
  static void selection() {
    if (GameSettings.instance.hapticsOn) HapticFeedback.selectionClick();
  }

  static void light() {
    if (GameSettings.instance.hapticsOn) HapticFeedback.lightImpact();
  }

  static void medium() {
    if (GameSettings.instance.hapticsOn) HapticFeedback.mediumImpact();
  }

  static void heavy() {
    if (GameSettings.instance.hapticsOn) HapticFeedback.heavyImpact();
  }
}
