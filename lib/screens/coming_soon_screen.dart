import 'dart:math';

import 'package:flutter/material.dart';

import '../game/level_config.dart';
import '../widgets/candy_button.dart';
import '../widgets/sunset_background.dart';
import 'game_screen.dart';

/// Son seviye bitince açılır: zincirlerle kilitli "Yeni seviyeler yakında"
/// ekranı. Oyuncu buradan 1. seviyeye dönüp baştan oynayabilir.
class ComingSoonScreen extends StatefulWidget {
  final void Function(int level, int stars) onLevelComplete;

  const ComingSoonScreen({super.key, required this.onLevelComplete});

  @override
  State<ComingSoonScreen> createState() => _ComingSoonScreenState();
}

class _ComingSoonScreenState extends State<ComingSoonScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _swing = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat();

  @override
  void dispose() {
    _swing.dispose();
    super.dispose();
  }

  void _restart() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => GameScreen(
          config: levels.first,
          onLevelComplete: widget.onLevelComplete,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SunsetBackground(
      child: Scaffold(
        appBar: AppBar(),
        body: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              children: [
                Expanded(
                  child: AnimatedBuilder(
                    animation: _swing,
                    builder: (context, _) => CustomPaint(
                      size: Size.infinite,
                      painter: _ChainsPainter(_swing.value),
                    ),
                  ),
                ),
                Text(
                  'Yeni seviyeler yakında!',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    color: AppColors.onBg,
                    height: 1.15,
                    shadows: textShadow,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Tebrikler, ${levels.length} seviyenin hepsini bitirdin! '
                  'Yeni seviyeler hazırlanıyor. O zamana kadar baştan oynayıp '
                  'yıldızlarını ve rekorlarını geliştirebilirsin.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    color: AppColors.onBgSoft,
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: CandyButton(
                    color: AppColors.pink,
                    foregroundColor: Colors.white,
                    onPressed: _restart,
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.replay_rounded),
                        SizedBox(width: 8),
                        Text('Baştan başla'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: CandyButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Seviyeler'),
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

/// Çapraz iki zincir ve ortada hafifçe sallanan asma kilit.
class _ChainsPainter extends CustomPainter {
  final double t;

  _ChainsPainter(this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final span = size.shortestSide * 0.95;
    final linkLength = span / 9;
    final shake = sin(t * 2 * pi) * 0.025;

    for (final angle in [pi / 4 + shake, -pi / 4 - shake]) {
      _drawChain(canvas, center, angle, span, linkLength);
    }
    _drawLock(canvas, center, size.shortestSide * 0.36, sin(t * 2 * pi) * 0.12);
  }

  void _drawChain(
      Canvas canvas, Offset center, double angle, double span, double link) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    final count = (span / (link * 0.78)).floor();
    final start = -(count - 1) * link * 0.78 / 2;
    for (int i = 0; i < count; i++) {
      final x = start + i * link * 0.78;
      final flat = i.isEven;
      final rect = Rect.fromCenter(
        center: Offset(x, 0),
        width: link,
        height: flat ? link * 0.56 : link * 0.24,
      );
      final rrect = RRect.fromRectAndRadius(rect, Radius.circular(link * 0.3));
      canvas.drawRRect(
        rrect.shift(const Offset(0, 4)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = link * 0.16
          ..color = const Color(0x33000000),
      );
      canvas.drawRRect(
        rrect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = link * 0.16
          ..color = flat ? const Color(0xFFE9E4F0) : const Color(0xFFC9C0D6),
      );
    }
    canvas.restore();
  }

  void _drawLock(Canvas canvas, Offset center, double w, double tilt) {
    canvas.save();
    // Kilit, halkasının tepesinden asılı gibi sallanır.
    final pivot = center.translate(0, -w * 0.55);
    canvas.translate(pivot.dx, pivot.dy);
    canvas.rotate(tilt);
    canvas.translate(-pivot.dx, -pivot.dy);

    final bodyRect = Rect.fromCenter(
      center: center.translate(0, w * 0.18),
      width: w,
      height: w * 0.78,
    );
    // Halka
    final shackle = Path()
      ..moveTo(center.dx - w * 0.28, bodyRect.top + 2)
      ..lineTo(center.dx - w * 0.28, center.dy - w * 0.38)
      ..arcToPoint(
        Offset(center.dx + w * 0.28, center.dy - w * 0.38),
        radius: Radius.circular(w * 0.28),
      )
      ..lineTo(center.dx + w * 0.28, bodyRect.top + 2);
    canvas.drawPath(
      shackle,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.12
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFD8D0E4),
    );
    // Gövde
    final body = RRect.fromRectAndRadius(bodyRect, Radius.circular(w * 0.18));
    canvas.drawRRect(
      body.shift(Offset(0, w * 0.06)),
      Paint()..color = const Color(0xFFC94A86),
    );
    canvas.drawRRect(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFF8FC0), AppColors.pink],
        ).createShader(bodyRect),
    );
    // Parlaklık
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(bodyRect.left + w * 0.12, bodyRect.top + w * 0.08,
            w * 0.4, w * 0.1),
        Radius.circular(w),
      ),
      Paint()..color = const Color(0x55FFFFFF),
    );
    // Anahtar deliği
    final hole = bodyRect.center.translate(0, -w * 0.04);
    final holePaint = Paint()..color = const Color(0xFF4A2C5E);
    canvas.drawCircle(hole, w * 0.085, holePaint);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: hole.translate(0, w * 0.11), width: w * 0.07, height: w * 0.18),
        Radius.circular(w * 0.03),
      ),
      holePaint,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ChainsPainter old) => old.t != t;
}
