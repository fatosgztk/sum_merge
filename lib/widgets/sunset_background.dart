import 'dart:math';

import 'package:flutter/material.dart';

class AppColors {
  static const plum = Color(0xFF4A2C5E); // beyaz yüzeylerdeki yazılar
  static const plumSoft = Color(0xFF8A6A9E);
  static const onBg = Colors.white; // renkli arka plandaki yazılar
  static const onBgSoft = Color(0xE6FFFFFF);
  static const star = Color(0xFFFFC233);
  static const starEmptyOnBg = Color(0x80FFFFFF);
  static const starEmptyOnCard = Color(0x404A2C5E);
  static const glass = Color(0x40FFFFFF);
  static const glassBorder = Color(0xB3FFFFFF);
  static const card = Color(0xF2FFFFFF);
  static const hintYellow = Color(0xFFFFD34D);
  static const pink = Color(0xFFFF5FA2);
}

const List<Shadow> textShadow = [
  Shadow(color: Color(0x40000000), blurRadius: 6, offset: Offset(0, 2)),
];

/// Canlı gradyan arka plan ve yavaşça yükselen baloncuklar.
class SunsetBackground extends StatelessWidget {
  final Widget child;

  const SunsetBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFFFFC94D),
                Color(0xFFFF8E72),
                Color(0xFFFF5FA2),
                Color(0xFF8C6BFF),
              ],
              stops: [0.0, 0.35, 0.7, 1.0],
            ),
          ),
        ),
        const RepaintBoundary(child: _FloatingBubbles()),
        child,
      ],
    );
  }
}

class _Bubble {
  final double x;
  final double size;
  final double speed;
  final double phase;
  final double opacity;

  const _Bubble(this.x, this.size, this.speed, this.phase, this.opacity);
}

class _FloatingBubbles extends StatefulWidget {
  const _FloatingBubbles();

  @override
  State<_FloatingBubbles> createState() => _FloatingBubblesState();
}

class _FloatingBubblesState extends State<_FloatingBubbles>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Bubble> _bubbles;

  @override
  void initState() {
    super.initState();
    final rng = Random(7);
    _bubbles = List.generate(12, (_) {
      return _Bubble(
        rng.nextDouble(),
        24 + rng.nextDouble() * 70,
        0.5 + rng.nextDouble() * 0.5,
        rng.nextDouble(),
        0.08 + rng.nextDouble() * 0.1,
      );
    });
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 24),
    )..repeat();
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
        builder: (context, _) => CustomPaint(
          size: Size.infinite,
          painter: _BubblePainter(_bubbles, _controller.value),
        ),
      ),
    );
  }
}

class _BubblePainter extends CustomPainter {
  final List<_Bubble> bubbles;
  final double progress;

  _BubblePainter(this.bubbles, this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    for (final b in bubbles) {
      final cycle = (progress * b.speed + b.phase) % 1.0;
      final y = (1.1 - cycle * 1.3) * size.height;
      final sway = sin(progress * 2 * pi * b.speed + b.phase * 6) * 0.02;
      final x = (b.x + sway) * size.width;
      final paint = Paint()..color = Colors.white.withValues(alpha: b.opacity);
      canvas.drawCircle(Offset(x, y), b.size / 2, paint);
    }
  }

  @override
  bool shouldRepaint(_BubblePainter oldDelegate) =>
      oldDelegate.progress != progress;
}
