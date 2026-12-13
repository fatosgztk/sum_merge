import 'dart:async';
import 'dart:math';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../game/board_utils.dart';
import '../game/game_settings.dart';
import '../game/game_state.dart';
import '../game/solver.dart';
import '../game/sound_fx.dart';
import '../game/wallet.dart';
import '../widgets/candy_button.dart';
import '../widgets/cell_widget.dart';
import '../widgets/particle_burst.dart';
import '../widgets/sunset_background.dart';

/// Bir öğrenme adımı: küçük bir tahta ve oyuncunun kendisinin çözdüğü görev.
class _Lesson {
  final String title;
  final String text;
  final String doneText;
  final String stuckText;
  final int size;
  final List<int?> cells;

  /// Doluysa, el önce bu yanlış hamleyi gösterip neden olmadığını anlatır.
  final Move? wrongDemo;

  const _Lesson({
    required this.title,
    required this.text,
    required this.doneText,
    required this.stuckText,
    required this.size,
    required this.cells,
    this.wrongDemo,
  });
}

const List<_Lesson> _lessons = [
  _Lesson(
    title: 'Aynı sayıları birleştir',
    text: 'Bir topu parmağınla tut ve aynı sayıdaki topun üstüne sürükle. '
        '2 + 2 = 4 olur!',
    doneText: 'Süper! İki top birleşip tek top oldu.',
    stuckText: 'Hadi bir daha dene!',
    size: 3,
    cells: [
      null, null, null, //
      2, 2, null, //
      null, null, null, //
    ],
  ),
  _Lesson(
    title: 'Sadece yan yana ya da alt alta',
    text: 'Toplar yukarı, aşağı, sağa ve sola birleşir. Çapraz birleşmez! '
        'Dört topu tek topa indir.',
    doneText: 'Harika! Komşuları doğru kullandın.',
    stuckText: 'Takıldın! Kalan iki top çaprazda kaldı. '
        'Yenile butonuna basıp tekrar dene.',
    size: 3,
    cells: [
      2, 2, null, //
      2, 2, null, //
      null, null, null, //
    ],
    wrongDemo: Move(0, 4),
  ),
  _Lesson(
    title: 'Sırayı düşün',
    text: 'Top, bıraktığın yerde kalır. Hangi tarafa sürüklediğin önemli! '
        'Amaç: tahtada tek top bırakmak.',
    doneText: 'Mükemmel! Artık seviyelere hazırsın.',
    stuckText: 'Takıldın! Bu topların birleşebileceği komşu kalmadı. '
        'Yenile butonuna basıp diğer yöne sürüklemeyi dene.',
    size: 3,
    cells: [
      null, null, null, //
      2, 2, 4, //
      null, null, 8, //
    ],
  ),
];

class _Demo {
  final Move move;
  final bool valid;

  const _Demo(this.move, this.valid);
}

class _Burst {
  final int id;
  final int index;
  final Color color;

  _Burst(this.id, this.index, this.color);
}

/// "Nasıl Oynanır?" ekranı: el animasyonu gösterir, oyuncu kendisi dener.
class HowToPlayScreen extends StatefulWidget {
  const HowToPlayScreen({super.key});

  @override
  State<HowToPlayScreen> createState() => _HowToPlayScreenState();
}

class _HowToPlayScreenState extends State<HowToPlayScreen>
    with TickerProviderStateMixin {
  static const _errorColor = Color(0xFFE8455B);
  static const _goodColor = Color(0xFF3DBE6C);

  int _step = 0;
  late GameState _game;
  bool _done = false;
  bool _stuck = false;
  double _cellSize = 1;

  // Sürükleme
  int? _dragIndex;
  Offset _dragOffset = Offset.zero;
  Offset? _lastPointer;
  int? _hoverIndex;
  late final AnimationController _snapController;
  Animation<Offset>? _snapAnimation;

  // Efektler
  final Map<int, int> _popTokens = {};
  final List<_Burst> _bursts = [];
  int _nextBurstId = 0;

  // El animasyonu
  late final AnimationController _handController;
  List<_Demo> _demoQueue = [];
  int _demoIndex = 0;
  bool _handVisible = false;
  Timer? _handTimer;

  // Alttaki bilgi balonu
  String? _feedback;
  bool _feedbackGood = false;
  Timer? _feedbackTimer;

  bool get _isInfoStep => _step >= _lessons.length;
  int get _totalSteps => _lessons.length + 1;

  @override
  void initState() {
    super.initState();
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

    _handController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..addStatusListener((status) {
        if (status != AnimationStatus.completed) return;
        if (!mounted || !_handVisible) return;
        setState(() => _demoIndex++);
        _handController.forward(from: 0);
      });

    _resetStepState(0);
    _scheduleHand(const Duration(milliseconds: 700));
  }

  @override
  void dispose() {
    _handTimer?.cancel();
    _feedbackTimer?.cancel();
    _snapController.dispose();
    _handController.dispose();
    super.dispose();
  }

  // ---------- Adımlar ----------

  void _resetStepState(int step) {
    _step = step;
    _done = false;
    _stuck = false;
    _dragIndex = null;
    _dragOffset = Offset.zero;
    _hoverIndex = null;
    _lastPointer = null;
    _popTokens.clear();
    _bursts.clear();
    _feedback = null;
    _handVisible = false;
    if (!_isInfoStep) {
      final lesson = _lessons[step];
      _game = GameState(lesson.size, lesson.cells, const <Move>[]);
    }
  }

  void _loadStep(int step) {
    _handTimer?.cancel();
    _feedbackTimer?.cancel();
    _handController.stop();
    _snapController.stop();
    setState(() => _resetStepState(step));
    if (!_isInfoStep) _scheduleHand(const Duration(milliseconds: 700));
  }

  void _retry() {
    if (_isInfoStep) return;
    _feedbackTimer?.cancel();
    _snapController.stop();
    setState(() {
      _game.reset();
      _done = false;
      _stuck = false;
      _dragIndex = null;
      _dragOffset = Offset.zero;
      _hoverIndex = null;
      _bursts.clear();
      _feedback = null;
    });
    _scheduleHand(const Duration(milliseconds: 600));
  }

  void _next() {
    if (_isInfoStep) {
      Navigator.of(context).pop();
    } else {
      _loadStep(_step + 1);
    }
  }

  // ---------- El animasyonu ----------

  void _hideHand() {
    _handTimer?.cancel();
    _handController.stop();
    if (_handVisible) setState(() => _handVisible = false);
  }

  void _scheduleHand(Duration delay) {
    _hideHand();
    _handTimer = Timer(delay, () {
      if (!mounted || _isInfoStep || _done || _stuck || _dragIndex != null) {
        return;
      }
      final queue = _buildDemoQueue();
      if (queue.isEmpty) return;
      setState(() {
        _demoQueue = queue;
        _demoIndex = 0;
        _handVisible = true;
      });
      _handController.forward(from: 0);
    });
  }

  bool _isInitialBoard() {
    final initial = _lessons[_step].cells;
    for (int i = 0; i < initial.length; i++) {
      if (_game.cells[i] != initial[i]) return false;
    }
    return true;
  }

  List<_Demo> _buildDemoQueue() {
    final lesson = _lessons[_step];
    final queue = <_Demo>[];
    final wrong = lesson.wrongDemo;
    if (wrong != null && _isInitialBoard()) queue.add(_Demo(wrong, false));
    final hint = Solver.findHint(_game.cells, lesson.size, maxNodes: 5000);
    if (hint.status == HintStatus.found) queue.add(_Demo(hint.move!, true));
    return queue;
  }

  // ---------- Bilgi balonu ----------

  void _say(String text, {bool good = false, bool sticky = false}) {
    _feedbackTimer?.cancel();
    setState(() {
      _feedback = text;
      _feedbackGood = good;
    });
    if (!sticky) {
      _feedbackTimer = Timer(const Duration(milliseconds: 2800), () {
        if (mounted) setState(() => _feedback = null);
      });
    }
  }

  // ---------- Sürükleme ----------

  int? _indexAt(Offset p) {
    final size = _lessons[_step].size;
    if (p.dx < 0 || p.dy < 0) return null;
    final col = (p.dx / _cellSize).floor();
    final row = (p.dy / _cellSize).floor();
    if (col >= size || row >= size) return null;
    return row * size + col;
  }

  void _onPanStart(DragStartDetails details) {
    if (_done || _stuck) return;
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
    _hideHand();
    setState(() {
      _dragIndex = index;
      _dragOffset = Offset.zero;
      _hoverIndex = null;
      _lastPointer = details.localPosition;
    });
  }

  void _onPanUpdate(DragUpdateDetails details) {
    final from = _dragIndex;
    if (from == null || _snapController.isAnimating) return;

    final hover = _indexAt(details.localPosition);
    final isValid = hover != null && _game.canMerge(from, hover);
    final newHover = isValid ? hover : null;
    if (newHover != null && newHover != _hoverIndex) Haptics.light();
    setState(() {
      _dragOffset += details.delta;
      _hoverIndex = newHover;
      _lastPointer = details.localPosition;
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
      setState(() {
        _popTokens[to] = (_popTokens[to] ?? 0) + 1;
        _bursts.add(_Burst(_nextBurstId++, to, cellColor(newValue)));
        _dragIndex = null;
        _dragOffset = Offset.zero;
        _hoverIndex = null;
      });
      _afterMerge();
    } else {
      final pointer = _lastPointer;
      _explainMiss(from, pointer == null ? null : _indexAt(pointer));
      _snapBack();
      _scheduleHand(const Duration(seconds: 3));
    }
  }

  void _onPanCancel() {
    if (_dragIndex != null && !_snapController.isAnimating) {
      _snapBack();
      _scheduleHand(const Duration(seconds: 3));
    }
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

  /// Bırakılan yer neden olmadı, kısaca anlatır.
  void _explainMiss(int from, int? target) {
    if (target == null || target == from) return;
    final a = _game.cells[from];
    final b = _game.cells[target];
    final size = _lessons[_step].size;
    if (b == null) {
      _say('Topu başka bir topun üstüne bırakmalısın.');
      return;
    }
    final dr = (from ~/ size - target ~/ size).abs();
    final dc = (from % size - target % size).abs();
    if (a != b) {
      _say('Sadece aynı sayılar birleşir. $a ile $b birleşmez.');
    } else if (dr == 1 && dc == 1) {
      _say('Çapraz birleşmez! Sadece yan yana ya da alt alta.');
    } else {
      _say('Sadece birbirine değen toplar birleşir.');
    }
  }

  bool _hasAnyMove() {
    final size = _lessons[_step].size;
    for (int i = 0; i < _game.cells.length; i++) {
      if (_game.cells[i] == null) continue;
      for (final n in orthogonalNeighbors(i, size)) {
        if (_game.canMerge(i, n)) return true;
      }
    }
    return false;
  }

  Future<void> _afterMerge() async {
    final lesson = _lessons[_step];
    if (_game.isWon) {
      setState(() => _done = true);
      _say(lesson.doneText, good: true, sticky: true);
      await Future.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;
      Haptics.heavy();
      SoundFx.instance.win();
    } else if (!_hasAnyMove()) {
      setState(() => _stuck = true);
      Haptics.heavy();
      SoundFx.instance.wrong();
      _say(lesson.stuckText, sticky: true);
    } else {
      _scheduleHand(const Duration(milliseconds: 2500));
    }
  }

  // ---------- Çizim ----------

  Offset _center(int index, int size) => Offset(
        (index % size + 0.5) * _cellSize,
        (index ~/ size + 0.5) * _cellSize,
      );

  List<Widget> _buildCells(int size) {
    final widgets = <Widget>[];
    Widget? dragged;

    for (int i = 0; i < _game.cells.length; i++) {
      final left = (i % size) * _cellSize;
      final top = (i ~/ size) * _cellSize;
      final isDragged = i == _dragIndex;

      final cell = Positioned(
        key: ValueKey('cell-$i'),
        left: left + (isDragged ? _dragOffset.dx : 0),
        top: top + (isDragged ? _dragOffset.dy : 0),
        width: _cellSize,
        height: _cellSize,
        child: IgnorePointer(
          child: CellWidget(
            value: _game.cells[i],
            size: _cellSize,
            isDragging: isDragged,
            isValidTarget: i == _hoverIndex,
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

    if (_handVisible && _demoQueue.isNotEmpty && _dragIndex == null) {
      widgets.add(_buildHandLayer(size));
    }

    if (dragged != null) widgets.add(dragged);

    for (final burst in _bursts) {
      final left = (burst.index % size) * _cellSize;
      final top = (burst.index ~/ size) * _cellSize;
      widgets.add(Positioned(
        key: ValueKey('burst-${burst.id}'),
        left: left - _cellSize / 2,
        top: top - _cellSize / 2,
        width: _cellSize * 2,
        height: _cellSize * 2,
        child: IgnorePointer(
          child: ParticleBurst(
            color: burst.color,
            onDone: () {
              if (!mounted) return;
              setState(() => _bursts.removeWhere((b) => b.id == burst.id));
            },
          ),
        ),
      ));
    }
    return widgets;
  }

  /// Topu tutup sürükleyen parmak ve onunla giden yarı saydam top.
  Widget _buildHandLayer(int size) {
    final demo = _demoQueue[_demoIndex % _demoQueue.length];
    final value = _game.cells[demo.move.from];
    if (value == null) return const SizedBox.shrink();

    return Positioned.fill(
      key: const ValueKey('hand-layer'),
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: _handController,
          builder: (context, _) {
            final t = _handController.value;
            final from = _center(demo.move.from, size);
            final to = _center(demo.move.to, size);

            // 0.20–0.60 arası hedefe gider; yanlış hamlede geri seker.
            double travel;
            if (t < 0.2) {
              travel = 0;
            } else if (t < 0.6) {
              travel = Curves.easeInOut.transform((t - 0.2) / 0.4);
            } else if (demo.valid) {
              travel = 1;
            } else if (t < 0.8) {
              travel = 1 - Curves.easeOut.transform((t - 0.6) / 0.2);
            } else {
              travel = 0;
            }
            final pos = Offset.lerp(from, to, travel)!;

            double opacity;
            if (t < 0.1) {
              opacity = t / 0.1;
            } else if (t < 0.82) {
              opacity = 1;
            } else if (t < 0.95) {
              opacity = 1 - (t - 0.82) / 0.13;
            } else {
              opacity = 0;
            }

            final pressed = t >= 0.15 && t < (demo.valid ? 0.62 : 0.8);
            final showGhost = pressed;
            final showResult = demo.valid && t >= 0.62 && t < 0.92;
            final showCross = !demo.valid && t >= 0.58 && t < 0.88;
            final handSize = _cellSize * 0.75;

            return Stack(
              clipBehavior: Clip.none,
              children: [
                if (showGhost)
                  Positioned(
                    left: pos.dx - _cellSize / 2,
                    top: pos.dy - _cellSize / 2,
                    width: _cellSize,
                    height: _cellSize,
                    child: Opacity(
                      opacity: 0.8 * opacity,
                      child: CellWidget(
                        value: value,
                        size: _cellSize,
                        isDragging: true,
                      ),
                    ),
                  ),
                if (showResult)
                  Positioned(
                    left: to.dx - _cellSize,
                    top: to.dy - _cellSize * 0.95,
                    width: _cellSize * 2,
                    child: Center(
                      child: Opacity(
                        opacity: opacity,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: const [
                              BoxShadow(
                                color: Color(0x33000000),
                                blurRadius: 6,
                                offset: Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Text(
                            '$value + $value = ${value * 2}',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: AppColors.plum,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                if (showCross)
                  Positioned(
                    left: to.dx - _cellSize * 0.3,
                    top: to.dy - _cellSize * 0.3,
                    width: _cellSize * 0.6,
                    height: _cellSize * 0.6,
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: FittedBox(
                        child: Icon(Icons.close_rounded, color: _errorColor),
                      ),
                    ),
                  ),
                Positioned(
                  // Parmak ucu topun ortasına denk gelsin.
                  left: pos.dx - handSize * 0.42,
                  top: pos.dy - handSize * 0.08,
                  child: Opacity(
                    opacity: opacity,
                    child: Transform.scale(
                      scale: pressed ? 0.88 : 1.0,
                      child: Icon(
                        Icons.touch_app_rounded,
                        size: handSize,
                        color: Colors.white,
                        shadows: const [
                          Shadow(
                            color: Color(0x66000000),
                            blurRadius: 8,
                            offset: Offset(0, 3),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildBoard() {
    final lesson = _lessons[_step];
    return LayoutBuilder(
      builder: (context, constraints) {
        final boardSize =
            min(min(constraints.maxWidth, constraints.maxHeight), 360.0);
        _cellSize = boardSize / lesson.size;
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
              border: Border.all(color: AppColors.glassBorder, width: 3),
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
              children: _buildCells(lesson.size),
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfo() {
    Widget row(IconData icon, Color color, String title, String text) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppColors.plum,
                    ),
                  ),
                  Text(
                    text,
                    style: const TextStyle(
                      fontSize: 15,
                      color: AppColors.plumSoft,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(color: Color(0x33000000), offset: Offset(0, 5)),
        ],
      ),
      child: ListView(
        shrinkWrap: true,
        children: [
          row(Icons.flag_rounded, AppColors.pink, 'Amaç',
              'Tahtada tek top kalana kadar birleştir.'),
          row(Icons.timer_rounded, const Color(0xFFFF9F5A), 'Süre ve yıldız',
              'Ne kadar hızlı bitirirsen o kadar çok yıldız alırsın (en fazla 3).'),
          row(Icons.lightbulb_rounded, AppColors.hintYellow, 'İpucu',
              'Takılırsan sıradaki hamleyi gösterir (${Wallet.hintCost} yıldız).'),
          row(Icons.undo_rounded, const Color(0xFF9B6BFF), 'Geri al',
              'Son hamleni geri alır.'),
          row(Icons.refresh_rounded, const Color(0xFF3FA6F5), 'Baştan başla',
              'Seviyeyi ilk haline döndürür.'),
          row(Icons.stars_rounded, AppColors.star, 'Yıldız kazan',
              'Seviye bitirdikçe yıldız kazanırsın, ipucu için harcayabilirsin.'),
        ],
      ),
    );
  }

  Widget _buildHeaderCard() {
    final title = _isInfoStep ? 'Oyun ekranı' : _lessons[_step].title;
    final text = _isInfoStep
        ? 'Seviyelerde işine yarayacak birkaç şey:'
        : _lessons[_step].text;
    return Container(
      width: double.infinity,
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
          Text(
            '${_step + 1}. $title',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: AppColors.plum,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            text,
            style: const TextStyle(fontSize: 16, color: AppColors.plumSoft),
          ),
        ],
      ),
    );
  }

  Widget _buildDots() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (int i = 0; i < _totalSteps; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: i == _step ? 24 : 10,
            height: 10,
            decoration: BoxDecoration(
              color: i <= _step ? Colors.white : const Color(0x66FFFFFF),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
      ],
    );
  }

  Widget _buildFeedback() {
    final text = _feedback;
    return SizedBox(
      height: 64,
      child: Center(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: text == null
              ? const SizedBox.shrink()
              : Container(
                  key: ValueKey(text),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: _feedbackGood ? _goodColor : _errorColor,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: const [
                      BoxShadow(color: Color(0x33000000), offset: Offset(0, 3)),
                    ],
                  ),
                  child: Text(
                    text,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canContinue = _isInfoStep || _done;

    return SunsetBackground(
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'Nasıl Oynanır?',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: AppColors.onBg,
              shadows: textShadow,
            ),
          ),
          actions: [
            if (!_isInfoStep)
              TextButton(
                style: TextButton.styleFrom(foregroundColor: AppColors.onBg),
                onPressed: () => Navigator.of(context).pop(),
                child: const Text(
                  'Atla',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            const SizedBox(width: 8),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Column(
              children: [
                _buildDots(),
                const SizedBox(height: 12),
                _buildHeaderCard(),
                const SizedBox(height: 12),
                Expanded(
                  child: _isInfoStep
                      ? Align(alignment: Alignment.topCenter, child: _buildInfo())
                      : Center(child: _buildBoard()),
                ),
                if (!_isInfoStep) _buildFeedback(),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (_step > 0) ...[
                      CandyButton(
                        onPressed: () => _loadStep(_step - 1),
                        padding: const EdgeInsets.all(14),
                        child: const Icon(Icons.arrow_back_rounded),
                      ),
                      const SizedBox(width: 10),
                    ],
                    if (!_isInfoStep) ...[
                      CandyButton(
                        onPressed: _retry,
                        padding: const EdgeInsets.all(14),
                        child: const Icon(Icons.refresh_rounded),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: CandyButton(
                        color: AppColors.pink,
                        foregroundColor: Colors.white,
                        onPressed: canContinue ? _next : null,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_isInfoStep ? 'Oynamaya başla!' : 'Devam'),
                            const SizedBox(width: 6),
                            Icon(_isInfoStep
                                ? Icons.play_arrow_rounded
                                : Icons.arrow_forward_rounded),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
