import 'dart:async';
import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../game/game_settings.dart';
import '../game/game_state.dart';
import '../game/level_config.dart';
import '../game/progress_store.dart';
import '../game/puzzle_generator.dart';
import '../game/solver.dart';
import '../game/sound_fx.dart';
import '../game/wallet.dart';
import '../widgets/candy_button.dart';
import '../widgets/cell_widget.dart';
import '../widgets/coin_pill.dart';
import '../widgets/difficulty_chip.dart';
import '../widgets/particle_burst.dart';
import '../widgets/star_row.dart';
import '../widgets/sunset_background.dart';
import 'coming_soon_screen.dart';

class _Burst {
  final int id;
  final int index;
  final Color color;

  const _Burst(this.id, this.index, this.color);
}

class _Popup {
  final int id;
  final int index;
  final String text;

  const _Popup(this.id, this.index, this.text);
}

class GameScreen extends StatefulWidget {
  final LevelConfig config;
  final void Function(int level, int stars) onLevelComplete;
  final bool tutorial; // ilk oyunda ücretsiz yol gösterme

  const GameScreen({
    super.key,
    required this.config,
    required this.onLevelComplete,
    this.tutorial = false,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with TickerProviderStateMixin {
  late final Puzzle _puzzle;
  late final GameState _game;
  late final AnimationController _snapController;
  late final AnimationController _hintController;
  Animation<Offset>? _snapAnimation;

  int? _dragIndex;
  Offset _dragOffset = Offset.zero;
  int? _hoverIndex; // sadece geçerli hedefler
  double _cellSize = 1;

  final Map<int, int> _popTokens = {};
  final List<_Burst> _bursts = [];
  int _nextBurstId = 0;
  int? _hintFrom;
  int? _hintTo;

  final List<_Popup> _popups = [];
  int _nextPopupId = 0;
  int _combo = 0;
  DateTime? _lastMerge;

  int? _bestSeconds;
  bool _tutorialActive = false;
  bool _hintBusy = false;

  final Stopwatch _stopwatch = Stopwatch();
  Timer? _ticker;
  bool _finished = false;

  int get _size => _puzzle.size;

  @override
  void initState() {
    super.initState();
    _puzzle = PuzzleGenerator.generate(widget.config);
    _game = GameState(_puzzle.size, _puzzle.cells, _puzzle.solution);

    _snapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    )
      ..addListener(() {
        final animation = _snapAnimation;
        if (animation != null) setState(() => _dragOffset = animation.value);
      })
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          setState(() {
            _dragIndex = null;
            _dragOffset = Offset.zero;
          });
        }
      });

    _hintController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _startClock();
    _loadBestTime();

    if (widget.tutorial) {
      final hint = _game.findHint();
      if (hint.status == HintStatus.found) {
        _tutorialActive = true;
        _hintFrom = hint.move!.from;
        _hintTo = hint.move!.to;
        _hintController.repeat();
      }
    }
  }

  Future<void> _loadBestTime() async {
    final times = await ProgressStore.loadBestTimes();
    if (!mounted) return;
    setState(() => _bestSeconds = times[widget.config.level]);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _snapController.dispose();
    _hintController.dispose();
    super.dispose();
  }

  void _startClock() {
    _stopwatch
      ..reset()
      ..start();
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  String _formatTime(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  int? _indexAt(Offset p) {
    if (p.dx < 0 || p.dy < 0) return null;
    final col = (p.dx / _cellSize).floor();
    final row = (p.dy / _cellSize).floor();
    if (col >= _size || row >= _size) return null;
    return row * _size + col;
  }

  void _clearHint() {
    _hintFrom = null;
    _hintTo = null;
    _hintController.stop();
    _hintController.value = 0;
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  // ---------- Sürükleme ----------

  void _onPanStart(DragStartDetails details) {
    if (_finished) return;
    if (_snapController.isAnimating) {
      _snapController.stop();
      _dragIndex = null;
      _dragOffset = Offset.zero;
    }
    final index = _indexAt(details.localPosition);
    if (index == null || _game.cells[index] == null) {
      setState(() {});
      return;
    }
    Haptics.selection();
    setState(() {
      _dragIndex = index;
      _dragOffset = Offset.zero;
      _hoverIndex = null;
      _clearHint();
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final from = _dragIndex;
    if (from == null || _snapController.isAnimating) return;

    final hover = _indexAt(details.localPosition);
    final isValid = hover != null && _game.canMerge(from, hover);
    final newHover = isValid ? hover : null;
    if (newHover != null && newHover != _hoverIndex) {
      Haptics.light();
    }
    setState(() {
      _dragOffset += details.delta;
      _hoverIndex = newHover;
    });
  }

  void _onPanEnd(DragEndDetails details) {
    final from = _dragIndex;
    if (from == null || _snapController.isAnimating) return;
    final to = _hoverIndex;

    if (to != null && _game.merge(from, to)) {
      Haptics.medium();
      final newValue = _game.cells[to]!;
      SoundFx.instance.pop(newValue);

      // Hızlı art arda birleştirmeler kombo sayılır.
      final now = DateTime.now();
      final last = _lastMerge;
      _combo = last != null &&
              now.difference(last) < const Duration(milliseconds: 1500)
          ? _combo + 1
          : 1;
      _lastMerge = now;

      setState(() {
        _tutorialActive = false;
        _popTokens[to] = (_popTokens[to] ?? 0) + 1;
        _bursts.add(_Burst(_nextBurstId++, to, cellColor(newValue)));
        if (_combo >= 2) {
          _popups.add(_Popup(_nextPopupId++, to, 'Kombo x$_combo!'));
        }
        _dragIndex = null;
        _dragOffset = Offset.zero;
        _hoverIndex = null;
      });
      if (_game.isWon) _onWin();
    } else {
      _snapBack();
    }
  }

  void _onPanCancel() {
    if (_dragIndex != null && !_snapController.isAnimating) _snapBack();
  }

  void _snapBack() {
    if (_dragOffset.distance > 8) {
      Haptics.light();
      SoundFx.instance.wrong(volume: 0.35);
    }
    _hoverIndex = null;
    _snapAnimation = Tween<Offset>(begin: _dragOffset, end: Offset.zero)
        .animate(CurvedAnimation(
      parent: _snapController,
      curve: Curves.elasticOut,
    ));
    _snapController.forward(from: 0);
  }

  // ---------- Butonlar ----------

  void _undo() {
    if (!_game.canUndo || _finished || _dragIndex != null) return;
    setState(() {
      _game.undo();
      _clearHint();
    });
  }

  void _restart() {
    if (_dragIndex != null) return;
    setState(() {
      _game.reset();
      _clearHint();
      _bursts.clear();
      _popups.clear();
      _combo = 0;
      _lastMerge = null;
      _tutorialActive = false;
      _finished = false;
    });
    _startClock();
  }

  Future<void> _showHint() async {
    if (_finished || _dragIndex != null || _hintBusy) return;
    if (!Wallet.instance.canAffordHint) {
      Haptics.heavy();
      SoundFx.instance.wrong();
      _showMessage(
          'İpucu için ${Wallet.hintCost} yıldız gerekli. Bölüm bitirerek yıldız kazan!');
      return;
    }

    final askedKey = _game.boardKey;
    final before = List<int?>.of(_game.cells);
    setState(() {
      _hintBusy = true;
      _clearHint();
    });

    HintResult result;
    try {
      result = await _game.findHintAsync();
    } catch (_) {
      result = const HintResult(Hint(HintStatus.tooHard));
    }
    if (!mounted) return;
    setState(() => _hintBusy = false);
    if (_finished) return;

    // Arama sürerken oyuncu hamle yaptıysa sonuç eskidi; yıldız harcanmaz.
    if (!_game.applyHintResult(result, askedKey)) return;

    final move = result.hint.move;
    final rewound = result.rewindSteps;
    setState(() {
      // Geri sarmada değişen hücreler "pop" yapsın.
      for (int i = 0; i < _game.cells.length; i++) {
        if (_game.cells[i] != null && _game.cells[i] != before[i]) {
          _popTokens[i] = (_popTokens[i] ?? 0) + 1;
        }
      }
      if (move != null) {
        _hintFrom = move.from;
        _hintTo = move.to;
      }
    });

    if (move == null) {
      _showMessage(result.hint.status == HintStatus.noSolution
          ? 'İpucu bulunamadı, yeniden başlamayı dene.'
          : 'Şu an ipucu bulunamadı. Birkaç hamle yapıp tekrar dene.');
      return;
    }

    Wallet.instance.spend(Wallet.hintCost);
    _hintController.repeat();
    if (rewound > 0) {
      SoundFx.instance.rewind();
      _showMessage(result.hint.status == HintStatus.noSolution
          ? 'Çıkmaza girmiştin, $rewound hamle geri alındı. İpucu gösteriliyor.'
          : 'Bu durumdan kesin bir yol bulunamadı. Çözümü garanti olan '
              'duruma $rewound hamle geri alındı, ipucu gösteriliyor.');
    } else {
      SoundFx.instance.hint();
    }
  }

  // ---------- Kazanma ----------

  Future<void> _onWin() async {
    _finished = true;
    _stopwatch.stop();
    _ticker?.cancel();
    final elapsed = _stopwatch.elapsed;
    final stars = widget.config.starsFor(elapsed);
    final reward = widget.config.reward;
    widget.onLevelComplete(widget.config.level, stars);
    Wallet.instance.add(reward);

    // En iyi süre kontrolü
    final seconds = elapsed.inSeconds;
    final previousBest = _bestSeconds;
    final isRecord = previousBest == null || seconds < previousBest;
    if (isRecord) {
      _bestSeconds = seconds;
      final times = await ProgressStore.loadBestTimes();
      times[widget.config.level] = seconds;
      await ProgressStore.saveBestTimes(times);
    }

    await Future.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    Haptics.heavy();
    SoundFx.instance.win();
    _showWinDialog(stars, elapsed, reward, isRecord, previousBest);
  }

  void _showWinDialog(
    int stars,
    Duration elapsed,
    int reward,
    bool isRecord,
    int? previousBest,
  ) {
    final config = widget.config;
    final isLast = config.level >= levels.length;
    // Son seviyeden sonra "Yakında" ekranı açılır (oradan başa dönülür).
    final nextConfig = levels[config.level % levels.length];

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
              const Text(
                'Tebrikler!',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  color: AppColors.plum,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Seviye ${config.level}',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                      color: AppColors.plumSoft,
                    ),
                  ),
                  const SizedBox(width: 8),
                  DifficultyChip(difficulty: config.difficulty, small: true),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  3,
                  (i) => _AnimatedStar(
                    filled: i < stars,
                    delay: Duration(milliseconds: 200 + 250 * i),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Süre: ${_formatTime(elapsed)}',
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: AppColors.plum,
                ),
              ),
              const SizedBox(height: 4),
              if (isRecord)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.pink,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Text(
                    'Yeni rekor!',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                )
              else if (previousBest != null)
                Text(
                  'En iyi: ${_formatTime(Duration(seconds: previousBest))}',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.plumSoft,
                  ),
                ),
              const SizedBox(height: 10),
              _RewardRow(reward: reward),
              if (stars < 3) ...[
                const SizedBox(height: 4),
                Text(
                  '3 yıldız için ${config.threeStarSeconds} saniyenin altında bitir',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.plumSoft,
                  ),
                ),
              ],
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: CandyButton(
                      color: const Color(0xFFF1E6F5),
                      onPressed: () {
                        Navigator.of(dialogContext).pop();
                        Navigator.of(context).pop();
                      },
                      child: const Text('Seviyeler'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: CandyButton(
                      color: AppColors.pink,
                      foregroundColor: Colors.white,
                      onPressed: () {
                        Navigator.of(dialogContext).pop();
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            // Son seviyeden sonra "Yakında" ekranı gelir,
                            // oradan baştan başlanabilir.
                            builder: (_) => isLast
                                ? ComingSoonScreen(
                                    onLevelComplete: widget.onLevelComplete,
                                  )
                                : GameScreen(
                                    config: nextConfig,
                                    onLevelComplete: widget.onLevelComplete,
                                  ),
                          ),
                        );
                      },
                      child: const Text('Sonraki'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Çizim ----------

  /// İpucunda hücrenin yarı saydam kopyası hedefe kayar, sonra tekrar eder.
  Widget _buildHintGhost(int from, int to) {
    final fromCol = from % _size;
    final fromRow = from ~/ _size;
    final dx = (to % _size - fromCol) * _cellSize;
    final dy = (to ~/ _size - fromRow) * _cellSize;

    return Positioned(
      key: const ValueKey('hint-ghost'),
      left: fromCol * _cellSize,
      top: fromRow * _cellSize,
      width: _cellSize,
      height: _cellSize,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _hintController,
          builder: (context, child) {
            final v = _hintController.value;
            const moveEnd = 0.6;
            final move = Curves.easeInOutCubic
                .transform((v / moveEnd).clamp(0.0, 1.0));
            final opacity = v < moveEnd
                ? 0.8
                : 0.8 * (1 - (v - moveEnd) / (1 - moveEnd));
            return Transform.translate(
              offset: Offset(dx * move, dy * move),
              child: Opacity(opacity: opacity.clamp(0.0, 1.0), child: child),
            );
          },
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CellWidget(value: _game.cells[from], size: _cellSize),
              ),
              Positioned(
                right: _cellSize * 0.04,
                bottom: 0,
                child: Icon(
                  Icons.touch_app_rounded,
                  size: _cellSize * 0.38,
                  color: Colors.white,
                  shadows: const [
                    Shadow(color: Color(0x66000000), blurRadius: 6),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildCells() {
    final widgets = <Widget>[];
    Widget? dragged;

    for (int i = 0; i < _game.cells.length; i++) {
      final left = (i % _size) * _cellSize;
      final top = (i ~/ _size) * _cellSize;
      final isDragged = i == _dragIndex;

      final cell = Positioned(
        key: ValueKey('cell-$i'),
        left: left,
        top: top,
        width: _cellSize,
        height: _cellSize,
        child: Transform.translate(
          offset: isDragged ? _dragOffset : Offset.zero,
          child: CellWidget(
            value: _game.cells[i],
            size: _cellSize,
            isDragging: isDragged,
            isValidTarget: i == _hoverIndex,
            isHint: i == _hintFrom || i == _hintTo,
            popToken: _popTokens[i] ?? 0,
          ),
        ),
      );

      if (isDragged) {
        widgets.add(Positioned(
          key: ValueKey('slot-$i'),
          left: left,
          top: top,
          width: _cellSize,
          height: _cellSize,
          child: CellWidget(value: null, size: _cellSize),
        ));
        dragged = cell;
      } else {
        widgets.add(cell);
      }
    }

    final hintFrom = _hintFrom;
    final hintTo = _hintTo;
    if (hintFrom != null && hintTo != null && _game.cells[hintFrom] != null) {
      widgets.add(_buildHintGhost(hintFrom, hintTo));
    }

    if (dragged != null) widgets.add(dragged);

    for (final burst in _bursts) {
      final left = (burst.index % _size) * _cellSize;
      final top = (burst.index ~/ _size) * _cellSize;
      widgets.add(Positioned(
        key: ValueKey('burst-${burst.id}'),
        left: left - _cellSize / 2,
        top: top - _cellSize / 2,
        width: _cellSize * 2,
        height: _cellSize * 2,
        child: ParticleBurst(
          color: burst.color,
          onDone: () {
            if (!mounted) return;
            setState(() => _bursts.removeWhere((b) => b.id == burst.id));
          },
        ),
      ));
    }
    for (final popup in _popups) {
      final left = (popup.index % _size) * _cellSize;
      final top = (popup.index ~/ _size) * _cellSize;
      widgets.add(Positioned(
        key: ValueKey('popup-${popup.id}'),
        left: left - _cellSize,
        top: top - _cellSize * 0.4,
        width: _cellSize * 3,
        height: _cellSize * 0.6,
        child: _FloatingText(
          text: popup.text,
          rise: _cellSize * 0.6,
          onDone: () {
            if (!mounted) return;
            setState(() => _popups.removeWhere((p) => p.id == popup.id));
          },
        ),
      ));
    }
    return widgets;
  }

  Widget _pill({required Widget child}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.glass,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.glassBorder, width: 1.5),
      ),
      child: DefaultTextStyle.merge(
        style: const TextStyle(
          color: AppColors.onBg,
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final config = widget.config;
    final elapsed = _stopwatch.elapsed;

    return SunsetBackground(
      child: Scaffold(
        appBar: AppBar(
          actions: [
            ListenableBuilder(
              listenable: GameSettings.instance,
              builder: (context, _) {
                final on = GameSettings.instance.soundOn;
                return IconButton(
                  tooltip: on ? 'Sesi kapat' : 'Sesi aç',
                  icon: Icon(
                    on ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                    color: AppColors.onBg,
                  ),
                  onPressed: () => GameSettings.instance.setSound(!on),
                );
              },
            ),
            const CoinPill(),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: _pill(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.timer_rounded,
                        size: 18, color: AppColors.onBg),
                    const SizedBox(width: 4),
                    Text(_formatTime(elapsed)),
                  ],
                ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              Text(
                'Seviye ${config.level}',
                style: const TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.w700,
                  color: AppColors.onBg,
                  height: 1.1,
                  shadows: textShadow,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  DifficultyChip(difficulty: config.difficulty),
                  const SizedBox(width: 8),
                  _pill(child: Text('Kalan: ${_game.remaining}')),
                ],
              ),
              const SizedBox(height: 10),
              StarRow(stars: config.starsFor(elapsed), size: 32),
              Text(
                '3 yıldız: ${config.threeStarSeconds} sn, '
                '2 yıldız: ${config.twoStarSeconds} sn'
                '${_bestSeconds != null ? ', en iyi: ${_formatTime(Duration(seconds: _bestSeconds!))}' : ''}',
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.onBgSoft,
                ),
              ),
              if (_tutorialActive) ...[
                const SizedBox(height: 8),
                _pill(
                  child: const Text('Aynı sayıları sürükleyip birleştir!'),
                ),
              ],
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final boardSize =
                            min(constraints.maxWidth, constraints.maxHeight);
                        _cellSize = boardSize / _size;
                        return GestureDetector(
                          dragStartBehavior: DragStartBehavior.down,
                          onPanStart: _onPanStart,
                          onPanUpdate: _onPanUpdate,
                          onPanEnd: _onPanEnd,
                          onPanCancel: _onPanCancel,
                          child: Container(
                            width: boardSize,
                            height: boardSize,
                            decoration: BoxDecoration(
                              color: const Color(0x33FFFFFF),
                              borderRadius: BorderRadius.circular(32),
                              border: Border.all(
                                color: AppColors.glassBorder,
                                width: 3,
                              ),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x26000000),
                                  blurRadius: 24,
                                  offset: Offset(0, 10),
                                ),
                              ],
                            ),
                            child: Stack(
                              clipBehavior: Clip.none,
                              children: _buildCells(),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: CandyButton(
                        onPressed: _game.canUndo && !_finished ? _undo : null,
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.undo_rounded),
                            SizedBox(width: 6),
                            Text('Geri al'),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: CandyButton(
                        color: AppColors.hintYellow,
                        onPressed: _finished ? null : _showHint,
                        child: _hintBusy
                            ? const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: AppColors.plum,
                                    ),
                                  ),
                                  SizedBox(width: 8),
                                  Text('Aranıyor...'),
                                ],
                              )
                            : const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.lightbulb_rounded),
                                  SizedBox(width: 6),
                                  Text('İpucu'),
                                  SizedBox(width: 6),
                                  Icon(Icons.stars_rounded, size: 16),
                                  Text('50', style: TextStyle(fontSize: 13)),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    CandyButton(
                      onPressed: _restart,
                      padding: const EdgeInsets.all(14),
                      child: const Icon(Icons.refresh_rounded),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kazanma ekranında sırayla "pop" yaparak beliren yıldız.
class _AnimatedStar extends StatefulWidget {
  final bool filled;
  final Duration delay;

  const _AnimatedStar({required this.filled, required this.delay});

  @override
  State<_AnimatedStar> createState() => _AnimatedStarState();
}

class _AnimatedStarState extends State<_AnimatedStar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );
  late final Animation<double> _scale =
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut);

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.delay, () {
      if (!mounted) return;
      _controller.forward();
      if (widget.filled) {
        Haptics.light();
        SoundFx.instance.star();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ScaleTransition(
        scale: _scale,
        child: Icon(
          widget.filled ? Icons.star_rounded : Icons.star_outline_rounded,
          size: 56,
          color: widget.filled ? AppColors.star : AppColors.starEmptyOnCard,
        ),
      ),
    );
  }
}

/// Kazanma ekranında sayarak artan yıldız ödülü.
class _RewardRow extends StatefulWidget {
  final int reward;

  const _RewardRow({required this.reward});

  @override
  State<_RewardRow> createState() => _RewardRowState();
}

class _RewardRowState extends State<_RewardRow> {
  bool _started = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 1000), () {
      if (!mounted) return;
      setState(() => _started = true);
      SoundFx.instance.coin();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4D6),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.stars_rounded, color: AppColors.star, size: 26),
          const SizedBox(width: 6),
          TweenAnimationBuilder<int>(
            tween: IntTween(begin: 0, end: _started ? widget.reward : 0),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, value, _) => Text(
              '+$value',
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.plum,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Kombo gibi yukarı süzülüp kaybolan yazı.
class _FloatingText extends StatefulWidget {
  final String text;
  final double rise;
  final VoidCallback onDone;

  const _FloatingText({
    required this.text,
    required this.rise,
    required this.onDone,
  });

  @override
  State<_FloatingText> createState() => _FloatingTextState();
}

class _FloatingTextState extends State<_FloatingText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    _controller
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) widget.onDone();
      })
      ..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final v = _controller.value;
          final scale = v < 0.2 ? 0.6 + 2 * v : 1.0;
          final opacity = v < 0.6 ? 1.0 : 1 - (v - 0.6) / 0.4;
          return Transform.translate(
            offset: Offset(0, -widget.rise * Curves.easeOut.transform(v)),
            child: Opacity(
              opacity: opacity.clamp(0.0, 1.0),
              child: Transform.scale(scale: scale, child: child),
            ),
          );
        },
        child: FittedBox(
          child: Text(
            widget.text,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              shadows: [
                Shadow(color: Color(0x80000000), blurRadius: 6),
                Shadow(color: Color(0xFFFF5FA2), blurRadius: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
