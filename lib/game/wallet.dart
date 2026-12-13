import 'package:flutter/foundation.dart';

import 'progress_store.dart';

/// Oyuncunun yıldız bakiyesi (ödüller ve ipucu harcamaları).
class Wallet extends ChangeNotifier {
  Wallet._();
  static final Wallet instance = Wallet._();

  static const int startingCoins = 150;
  static const int hintCost = 50;

  int _coins = startingCoins;
  bool _loaded = false;

  int get coins => _coins;
  bool get canAffordHint => _coins >= hintCost;

  Future<void> load() async {
    if (_loaded) return;
    _coins = await ProgressStore.loadCoins(startingCoins);
    _loaded = true;
    notifyListeners();
  }

  void add(int amount) {
    _coins += amount;
    notifyListeners();
    ProgressStore.saveCoins(_coins);
  }

  void reset() {
    _coins = startingCoins;
    notifyListeners();
    ProgressStore.saveCoins(_coins);
  }

  bool spend(int amount) {
    if (_coins < amount) return false;
    _coins -= amount;
    notifyListeners();
    ProgressStore.saveCoins(_coins);
    return true;
  }
}
