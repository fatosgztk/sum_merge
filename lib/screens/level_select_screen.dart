import 'dart:math';

import 'package:flutter/material.dart';

import '../game/daily_reward.dart';
import '../game/game_settings.dart';
import '../game/level_config.dart';
import '../game/progress_store.dart';
import '../game/sound_fx.dart';
import '../game/wallet.dart';
import '../widgets/candy_button.dart';
import '../widgets/coin_pill.dart';
import '../widgets/difficulty_chip.dart';
import '../widgets/star_row.dart';
import '../widgets/sunset_background.dart';
import 'game_screen.dart';
import 'how_to_play_screen.dart';

class LevelSelectScreen extends StatefulWidget {
  const LevelSelectScreen({super.key});

  @override
  State<LevelSelectScreen> createState() => _LevelSelectScreenState();
}

class _LevelSelectScreenState extends State<LevelSelectScreen> {
  Map<int, int> _stars = {}; // seviye -> en iyi yıldız
  bool _loading = true;

  /// Tamamlanan en yüksek seviyenin bir sonrası açıktır.
  int get _unlocked {
    if (_stars.isEmpty) return 1;
    return min(_stars.keys.reduce(max) + 1, levels.length);
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final stars = await ProgressStore.loadStars();
    await Wallet.instance.load();
    await GameSettings.instance.load();
    if (!mounted) return;
    setState(() {
      _stars = stars;
      _loading = false;
    });

    final daily = await DailyReward.check();
    if (daily != null && mounted) _showDailyReward(daily);
  }

  void _showDailyReward(DailyReward daily) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.card_giftcard_rounded,
                  size: 64, color: AppColors.pink),
              const SizedBox(height: 8),
              const Text(
                'Günlük Ödül',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: AppColors.plum,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                daily.streak > 1
                    ? '${daily.streak}. gün üst üste geldin!'
                    : 'Her gün gel, ödülün büyüsün!',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15, color: AppColors.plumSoft),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.stars_rounded,
                      color: AppColors.star, size: 32),
                  const SizedBox(width: 6),
                  Text(
                    '+${daily.amount}',
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      color: AppColors.plum,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: CandyButton(
                  color: AppColors.pink,
                  foregroundColor: Colors.white,
                  onPressed: () {
                    daily.claim();
                    SoundFx.instance.coin();
                    Navigator.of(dialogContext).pop();
                  },
                  child: const Text('Topla'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openSettings() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => ListenableBuilder(
        listenable: GameSettings.instance,
        builder: (context, _) {
          final settings = GameSettings.instance;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Ayarlar',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: AppColors.plum,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    secondary: const Icon(Icons.volume_up_rounded,
                        color: AppColors.plum),
                    title: const Text('Ses',
                        style: TextStyle(color: AppColors.plum)),
                    value: settings.soundOn,
                    onChanged: settings.setSound,
                  ),
                  SwitchListTile(
                    secondary: const Icon(Icons.vibration_rounded,
                        color: AppColors.plum),
                    title: const Text('Titreşim',
                        style: TextStyle(color: AppColors.plum)),
                    value: settings.hapticsOn,
                    onChanged: settings.setHaptics,
                  ),
                  const Divider(),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFE8455B),
                    ),
                    icon: const Icon(Icons.restart_alt_rounded),
                    label: const Text('İlerlemeyi sıfırla'),
                    onPressed: () => _confirmReset(sheetContext),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmReset(BuildContext sheetContext) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('İlerleme sıfırlansın mı?'),
        content: const Text(
          'Tüm seviye yıldızların, bakiyen ve rekorların silinecek. '
          'Bu işlem geri alınamaz.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: const Color(0xFFE8455B),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Sıfırla'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ProgressStore.resetProgress();
    Wallet.instance.reset();
    if (!mounted) return;
    setState(() => _stars = {});
    if (sheetContext.mounted) Navigator.of(sheetContext).pop();
  }

  void _onLevelComplete(int level, int stars) {
    setState(() {
      _stars[level] = max(_stars[level] ?? 0, stars);
    });
    ProgressStore.saveStars(_stars);
  }

  void _open(LevelConfig config) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GameScreen(
          config: config,
          onLevelComplete: _onLevelComplete,
          tutorial: config.level == 1 && !_stars.containsKey(1),
        ),
      ),
    );
  }

  void _openHowToPlay() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const HowToPlayScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final completed = _stars.length;
    final totalStars = _stars.values.fold<int>(0, (a, b) => a + b);

    return SunsetBackground(
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Ayarlar',
            icon: const Icon(Icons.settings_rounded, color: AppColors.onBg),
            onPressed: _openSettings,
          ),
          title: const Text(
            'Seviyeler',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: AppColors.onBg,
              shadows: textShadow,
            ),
          ),
          actions: const [
            Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(child: CoinPill()),
            ),
          ],
        ),
        body: SafeArea(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.onBg),
                )
              : Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Column(
                    children: [
                      _ProgressCard(
                        completed: completed,
                        total: levels.length,
                        stars: totalStars,
                        maxStars: levels.length * 3,
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: CandyButton(
                          onPressed: _openHowToPlay,
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.help_rounded),
                              SizedBox(width: 8),
                              Text('Nasıl Oynanır?'),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: GridView.builder(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: 0.72,
                          ),
                          itemCount: levels.length,
                          itemBuilder: (context, i) {
                            final config = levels[i];
                            return _LevelTile(
                              config: config,
                              locked: config.level > _unlocked,
                              stars: _stars[config.level] ?? 0,
                              onTap: () => _open(config),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  final int completed;
  final int total;
  final int stars;
  final int maxStars;

  const _ProgressCard({
    required this.completed,
    required this.total,
    required this.stars,
    required this.maxStars,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(color: Color(0x33000000), offset: Offset(0, 5)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'İlerleme',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: AppColors.plum,
                ),
              ),
              const Spacer(),
              const Icon(Icons.star_rounded, color: AppColors.star, size: 26),
              const SizedBox(width: 4),
              Text(
                '$stars / $maxStars',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.plum,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: total == 0 ? 0 : completed / total),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (context, value, _) => LinearProgressIndicator(
                value: value,
                minHeight: 14,
                backgroundColor: const Color(0xFFF1E6F5),
                color: AppColors.pink,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$completed / $total seviye tamamlandı',
            style: const TextStyle(fontSize: 15, color: AppColors.plumSoft),
          ),
        ],
      ),
    );
  }
}

class _LevelTile extends StatelessWidget {
  final LevelConfig config;
  final bool locked;
  final int stars;
  final VoidCallback onTap;

  const _LevelTile({
    required this.config,
    required this.locked,
    required this.stars,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (locked) {
      return Container(
        margin: const EdgeInsets.only(bottom: 4),
        decoration: BoxDecoration(
          color: AppColors.glass,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.glassBorder, width: 1.5),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_rounded, color: AppColors.onBg, size: 26),
            const SizedBox(height: 8),
            DifficultyChip(difficulty: config.difficulty, small: true),
          ],
        ),
      );
    }

    return CandyButton(
      onPressed: onTap,
      radius: 20,
      padding: const EdgeInsets.all(6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${config.level}',
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: AppColors.plum,
            ),
          ),
          StarRow(
            stars: stars,
            size: 15,
            emptyColor: AppColors.starEmptyOnCard,
          ),
          const SizedBox(height: 6),
          DifficultyChip(difficulty: config.difficulty, small: true),
        ],
      ),
    );
  }
}
