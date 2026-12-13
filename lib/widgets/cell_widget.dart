import 'package:flutter/material.dart';

import 'sunset_background.dart';

// Değer büyüdükçe değişen şeker renkleri.
const List<Color> _palette = [
  Color(0xFFFFE27A), // 2
  Color(0xFFFFC266), // 4
  Color(0xFFFF9F5A), // 8
  Color(0xFFFF7B6B), // 16
  Color(0xFFFF5C8D), // 32
  Color(0xFFD45FD0), // 64
  Color(0xFF9B6BFF), // 128
  Color(0xFF6B7DFF), // 256
  Color(0xFF3FA6F5), // 512
  Color(0xFF26C1B0), // 1024
  Color(0xFF3DBE6C), // 2048
  Color(0xFF00897B), // 4096
  Color(0xFFE53935), // 8192+
];

int _paletteIndex(int value) =>
    (value.bitLength - 2).clamp(0, _palette.length - 1);

Color cellColor(int value) => _palette[_paletteIndex(value)];

Color cellTextColor(int value) =>
    _paletteIndex(value) >= 4 ? Colors.white : const Color(0xFF6B3A1E);

/// Çarpan toplarının (×2, ×3, ×4) kendi renkleri.
Color multiplierColor(int value) => switch (-value) {
      2 => const Color(0xFF1FB89A),
      3 => const Color(0xFF3F8EF5),
      _ => const Color(0xFF8E5BFF),
    };

class CellWidget extends StatefulWidget {
  final int? value;
  final double size;
  final bool isDragging;
  final bool isValidTarget;
  final bool isHint;
  final int popToken; // değeri artınca "pop" animasyonu oynar

  const CellWidget({
    super.key,
    required this.value,
    required this.size,
    this.isDragging = false,
    this.isValidTarget = false,
    this.isHint = false,
    this.popToken = 0,
  });

  @override
  State<CellWidget> createState() => _CellWidgetState();
}

class _CellWidgetState extends State<CellWidget> with TickerProviderStateMixin {
  late final AnimationController _popController;
  late final Animation<double> _popScale;
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _popController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _popScale = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.3)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 35,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.3, end: 1.0)
            .chain(CurveTween(curve: Curves.elasticOut)),
        weight: 65,
      ),
    ]).animate(_popController);

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    if (widget.isHint) _pulseController.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(CellWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.popToken != oldWidget.popToken) {
      _popController.forward(from: 0);
    }
    if (widget.isHint && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (!widget.isHint && _pulseController.isAnimating) {
      _pulseController.stop();
      _pulseController.value = 0;
    }
  }

  @override
  void dispose() {
    _popController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final value = widget.value;
    if (value == null) {
      final dot = widget.size * 0.16;
      return Center(
        child: Container(
          width: dot,
          height: dot,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0x8CFFFFFF),
          ),
        ),
      );
    }

    // Çarpan topu: beyaz şeker top, üstünde renkli "×3" yazısı.
    final isMultiplier = value < 0;
    final accent = isMultiplier ? multiplierColor(value) : null;
    final color = isMultiplier ? const Color(0xFFFFFBFE) : cellColor(value);
    final rim = isMultiplier
        ? Color.lerp(accent, Colors.black, 0.1)!
        : Color.lerp(color, Colors.black, 0.2)!;
    final textColor = isMultiplier ? accent! : cellTextColor(value);
    final label = isMultiplier ? '×${-value}' : '$value';
    final diameter = widget.size * 0.8;
    final lift = widget.isDragging ? 1.12 : (widget.isValidTarget ? 1.08 : 1.0);

    Color borderColor = isMultiplier ? accent! : Colors.transparent;
    if (widget.isValidTarget) borderColor = Colors.white;
    if (widget.isHint) borderColor = AppColors.hintYellow;

    return Center(
      child: AnimatedBuilder(
        animation: Listenable.merge([_popController, _pulseController]),
        builder: (context, child) {
          final pulse = 1 + 0.08 * _pulseController.value;
          return Transform.scale(scale: _popScale.value * pulse, child: child);
        },
        child: AnimatedScale(
          scale: lift,
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: diameter,
            height: diameter,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                center: const Alignment(-0.35, -0.45),
                radius: 1.0,
                colors: isMultiplier
                    ? [Colors.white, Color.lerp(color, accent, 0.12)!]
                    : [Color.lerp(color, Colors.white, 0.4)!, color],
              ),
              border: Border.all(color: borderColor, width: 4),
              boxShadow: [
                BoxShadow(
                  color: rim,
                  offset: Offset(0, widget.isDragging ? 6 : 4),
                ),
                BoxShadow(
                  color: (accent ?? color).withValues(
                      alpha: widget.isDragging ? 0.6 : 0.35),
                  blurRadius: widget.isDragging ? 22 : 10,
                  offset: Offset(0, widget.isDragging ? 12 : 6),
                ),
              ],
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Şeker parlaklığı
                Positioned(
                  top: diameter * 0.08,
                  left: diameter * 0.2,
                  width: diameter * 0.38,
                  height: diameter * 0.15,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: const Color(0x59FFFFFF),
                      borderRadius: BorderRadius.circular(diameter),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(diameter * 0.18),
                  child: FittedBox(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: diameter * 0.42,
                        color: textColor,
                        shadows: textColor == Colors.white
                            ? const [
                                Shadow(
                                  color: Color(0x40000000),
                                  blurRadius: 4,
                                  offset: Offset(0, 1),
                                ),
                              ]
                            : null,
                      ),
                    ),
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
