import 'dart:math';

import 'package:flutter/material.dart';

/// Birleşmede hücrenin etrafına saçılan parçacıklar ve genişleyen halka.
class ParticleBurst extends StatefulWidget {
  final Color color;
  final VoidCallback onDone;

  const ParticleBurst({super.key, required this.color, required this.onDone});

  @override
  State<ParticleBurst> createState() => _ParticleBurstState();
}

class _Particle {
  final double angle;
  final double speed;
  final double radius;
  final bool light;

  const _Particle(this.angle, this.speed, this.radius, this.light);
}

class _ParticleBurstState extends State<ParticleBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_Particle> _particles;

  @override
  void initState() {
    super.initState();
    final rng = Random();
    const count = 18;
    _particles = List.generate(count, (i) {
      return _Particle(
        2 * pi * i / count + rng.nextDouble() * 0.35,
        0.55 + rng.nextDouble() * 0.45,
        2.5 + rng.nextDouble() * 4.5,
        i % 3 == 0,
      );
    });
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )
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
        builder: (context, _) => CustomPaint(
          size: Size.infinite,
          painter: _BurstPainter(_particles, _controller.value, widget.color),
        ),
      ),
    );
  }
}

class _BurstPainter extends CustomPainter {
  final List<_Particle> particles;
  final double progress;
  final Color color;

  _BurstPainter(this.particles, this.progress, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final maxDist = size.shortestSide / 2;
    final t = Curves.easeOutCubic.transform(progress);
    final fade = 1 - progress;

    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3 * fade + 0.5
      ..color = color.withValues(alpha: 0.55 * fade);
    canvas.drawCircle(center, maxDist * 0.75 * t, ring);

    for (final p in particles) {
      final distance = maxDist * p.speed * t;
      final position = center + Offset(cos(p.angle), sin(p.angle)) * distance;
      final paint = Paint()
        ..color = (p.light ? Colors.white : color).withValues(alpha: fade);
      canvas.drawCircle(position, p.radius * (1 - 0.6 * progress), paint);
    }
  }

  @override
  bool shouldRepaint(_BurstPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
