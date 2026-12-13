import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../widgets/cell_widget.dart';
import '../widgets/sunset_background.dart';
import 'level_select_screen.dart';

/// Açılışta 2 saniye görünen ekran: 3D dönen şeker toplar, dönen küpler
/// ve kabartmalı oyun adı.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  static const _appName = 'Mergemallow';

  late final AnimationController _orbit = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3200),
  )..repeat();
  late final AnimationController _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..forward();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 2), _goNext);
  }

  void _goNext() {
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 450),
        pageBuilder: (_, __, ___) => const LevelSelectScreen(),
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _orbit.dispose();
    _intro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SunsetBackground(
      child: Scaffold(
        body: Center(
          child: AspectRatio(
            aspectRatio: 1,
            child: AnimatedBuilder(
              animation: Listenable.merge([_orbit, _intro]),
              builder: (context, _) {
                final t = _orbit.value;
                final intro = _intro.value;
                final titleScale =
                    Curves.elasticOut.transform(intro).clamp(0.0, 1.3);
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _CubesPainter(t, intro),
                      ),
                    ),
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _OrbitPainter(t, intro, front: false),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Transform.scale(
                        scale: titleScale,
                        child: Opacity(
                          opacity: intro.clamp(0.0, 1.0),
                          child: const FittedBox(child: _Title3D(_appName)),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _OrbitPainter(t, intro, front: true),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// Kabartmalı (katmanlı gölgeli) oyun adı.
class _Title3D extends StatelessWidget {
  final String text;

  const _Title3D(this.text);

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(fontSize: 54, fontWeight: FontWeight.w700);
    return Stack(
      children: [
        for (int i = 7; i >= 1; i--)
          Transform.translate(
            offset: Offset(0, i.toDouble()),
            child: Text(
              text,
              style: style.copyWith(
                color: Color.lerp(
                  const Color(0xFFD63F86),
                  const Color(0xFF7A1F5C),
                  i / 7,
                ),
              ),
            ),
          ),
        Text(
          text,
          style: style.copyWith(
            color: Colors.white,
            shadows: const [
              Shadow(color: Color(0x33000000), blurRadius: 18, offset: Offset(0, 12)),
            ],
          ),
        ),
      ],
    );
  }
}

/// Başlığın etrafında eğik bir çember üzerinde dönen 3D şeker toplar.
/// Arkadaki toplar başlığın arkasında, öndekiler önünde çizilir.
class _OrbitPainter extends CustomPainter {
  final double t;
  final double intro;
  final bool front;

  _OrbitPainter(this.t, this.intro, {required this.front});

  static const _values = [2, 4, 8, 16, 32, 64, 128, 256];

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width * 0.38;
    const focal = 3.0;
    final appear = Curves.easeOutBack.transform(intro.clamp(0.0, 1.0));

    final spheres = <({double x, double y, double z, double r, Color c})>[];
    for (int i = 0; i < _values.length; i++) {
      final angle = 2 * pi * (i / _values.length + t);
      final x = cos(angle);
      final z = sin(angle);
      final bob = sin(2 * pi * (t * 2) + i) * 0.05;
      final y = z * 0.32 + bob;
      final scale = focal / (focal - z);
      final baseR = size.width * (0.045 + (i % 3) * 0.012);
      spheres.add((
        x: center.dx + x * radius * scale,
        y: center.dy + y * radius * scale,
        z: z,
        r: baseR * scale * appear,
        c: cellColor(_values[i]),
      ));
    }
    spheres.sort((a, b) => a.z.compareTo(b.z));

    for (final s in spheres) {
      if ((s.z >= 0) != front || s.r <= 0) continue;
      final rect = Rect.fromCircle(center: Offset(s.x, s.y), radius: s.r);
      // yumuşak gölge
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(s.x, s.y + s.r * 1.1),
          width: s.r * 1.6,
          height: s.r * 0.45,
        ),
        Paint()
          ..color = const Color(0x33000000)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
      // küre
      canvas.drawCircle(
        Offset(s.x, s.y),
        s.r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.35, -0.4),
            radius: 1.0,
            colors: [
              Color.lerp(s.c, Colors.white, 0.55)!,
              s.c,
              Color.lerp(s.c, Colors.black, 0.25)!,
            ],
            stops: const [0.0, 0.55, 1.0],
          ).createShader(rect),
      );
      // parlama
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(s.x - s.r * 0.3, s.y - s.r * 0.42),
          width: s.r * 0.7,
          height: s.r * 0.32,
        ),
        Paint()..color = const Color(0x8CFFFFFF),
      );
    }
  }

  @override
  bool shouldRepaint(_OrbitPainter old) =>
      old.t != t || old.intro != intro || old.front != front;
}

/// Köşelerde kendi etrafında dönen iki gölgeli küp.
class _CubesPainter extends CustomPainter {
  final double t;
  final double intro;

  _CubesPainter(this.t, this.intro);

  static const _vertices = [
    [-1.0, -1.0, -1.0], [1.0, -1.0, -1.0], [1.0, 1.0, -1.0], [-1.0, 1.0, -1.0],
    [-1.0, -1.0, 1.0], [1.0, -1.0, 1.0], [1.0, 1.0, 1.0], [-1.0, 1.0, 1.0],
  ];
  static const _faces = [
    [0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4],
    [2, 3, 7, 6], [1, 2, 6, 5], [0, 3, 7, 4],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final appear = Curves.easeOut.transform(intro.clamp(0.0, 1.0));
    _drawCube(canvas, Offset(size.width * 0.15, size.height * 0.16),
        size.width * 0.06 * appear, t, const Color(0xFF9B6BFF));
    _drawCube(canvas, Offset(size.width * 0.86, size.height * 0.84),
        size.width * 0.07 * appear, -t * 0.8, const Color(0xFF3FA6F5));
  }

  void _drawCube(Canvas canvas, Offset c, double s, double t, Color color) {
    if (s <= 0) return;
    final ax = 2 * pi * t;
    final ay = 2 * pi * t * 0.7;
    final rotated = _vertices.map((v) {
      // Y ekseni
      var x = v[0] * cos(ay) + v[2] * sin(ay);
      var z = -v[0] * sin(ay) + v[2] * cos(ay);
      var y = v[1];
      // X ekseni
      final y2 = y * cos(ax) - z * sin(ax);
      final z2 = y * sin(ax) + z * cos(ax);
      return [x, y2, z2];
    }).toList();

    final faces = _faces.map((f) {
      final avgZ = f.map((i) => rotated[i][2]).reduce((a, b) => a + b) / 4;
      // yüzey normali (z bileşeni ışık için yeterli)
      final a = rotated[f[0]], b = rotated[f[1]], d = rotated[f[3]];
      final ux = b[0] - a[0], uy = b[1] - a[1], uz = b[2] - a[2];
      final vx = d[0] - a[0], vy = d[1] - a[1], vz = d[2] - a[2];
      final nx = uy * vz - uz * vy;
      final ny = uz * vx - ux * vz;
      final nz = ux * vy - uy * vx;
      final len = sqrt(nx * nx + ny * ny + nz * nz);
      final light = ((-nx * 0.4 - ny * 0.5 + nz * 0.75) / len).abs();
      return (face: f, z: avgZ, light: light);
    }).toList()
      ..sort((p, q) => p.z.compareTo(q.z));

    for (final f in faces) {
      final path = Path();
      for (int k = 0; k < 4; k++) {
        final v = rotated[f.face[k]];
        final p = Offset(c.dx + v[0] * s, c.dy + v[1] * s);
        k == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
      path.close();
      final shade = Color.lerp(
        Color.lerp(color, Colors.black, 0.35)!,
        Color.lerp(color, Colors.white, 0.35)!,
        f.light,
      )!;
      canvas.drawPath(path, Paint()..color = shade.withValues(alpha: 0.85));
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..color = const Color(0x66FFFFFF),
      );
    }
  }

  @override
  bool shouldRepaint(_CubesPainter old) => old.t != t || old.intro != intro;
}
