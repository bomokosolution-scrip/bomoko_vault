import 'dart:math';

import 'package:flutter/material.dart';

/// Fond global : dégradé animé au changement de thème + particules + filigrane.
class Backdrop extends StatelessWidget {
  final Widget child;
  const Backdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final colors = dark
        ? const [Color(0xFF4A2300), Color(0xFF5C0F14), Color(0xFF0B1030)]
        : const [Color(0xFFFFD27A), Color(0xFFFF8A6B), Color(0xFF9FB4FF)];
    return Stack(
      fit: StackFit.expand,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 600),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors,
            ),
          ),
        ),
        ParticleField(color: dark ? Colors.white : const Color(0xFF7A2E00)),
        const Watermark(),
        child,
      ],
    );
  }
}

class _P {
  final double x, y, r, sway, phase;
  final int cycles, swayCycles;
  _P(Random rnd)
      : x = rnd.nextDouble(),
        y = rnd.nextDouble(),
        r = 1.2 + rnd.nextDouble() * 2.6,
        sway = 0.01 + rnd.nextDouble() * 0.03,
        phase = rnd.nextDouble() * 2 * pi,
        cycles = 1 + rnd.nextInt(3),
        swayCycles = 1 + rnd.nextInt(3);
}

class ParticleField extends StatefulWidget {
  final Color color;
  const ParticleField({super.key, required this.color});

  @override
  State<ParticleField> createState() => _ParticleFieldState();
}

class _ParticleFieldState extends State<ParticleField>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 28))
        ..repeat();
  final _rnd = Random(7);
  late final List<_P> _ps = List.generate(42, (_) => _P(_rnd));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (_, __) => CustomPaint(
            size: Size.infinite,
            painter: _ParticlePainter(_ps, _c.value, widget.color),
          ),
        ),
      ),
    );
  }
}

class _ParticlePainter extends CustomPainter {
  final List<_P> ps;
  final double t;
  final Color color;
  _ParticlePainter(this.ps, this.t, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final pts = <Offset>[];
    final dot = Paint()..color = color.withValues(alpha: .35);
    for (final p in ps) {
      final dx = (p.x + sin(2 * pi * t * p.swayCycles + p.phase) * p.sway) *
          size.width;
      final dy = ((p.y - t * p.cycles) % 1.0) * size.height;
      final o = Offset(dx, dy);
      pts.add(o);
      canvas.drawCircle(o, p.r, dot);
    }
    final line = Paint()..strokeWidth = .8;
    for (var i = 0; i < pts.length; i++) {
      for (var j = i + 1; j < pts.length; j++) {
        final d = (pts[i] - pts[j]).distance;
        if (d < 100) {
          line.color = color.withValues(alpha: .16 * (1 - d / 100));
          canvas.drawLine(pts[i], pts[j], line);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_ParticlePainter old) => old.t != t || old.color != color;
}

/// Filigrane « Bomoko Solution » : reflet lumineux qui balaie le texte + flottement.
class Watermark extends StatefulWidget {
  const Watermark({super.key});

  @override
  State<Watermark> createState() => _WatermarkState();
}

class _WatermarkState extends State<Watermark>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 4))
        ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = dark ? Colors.white : const Color(0xFF3A1200);
    return IgnorePointer(
      child: Center(
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, __) {
              final v = _c.value * 1.6 - .3;
              final a = (v - .3).clamp(0.0, 1.0);
              final b = v.clamp(0.0, 1.0);
              final c = (v + .3).clamp(0.0, 1.0);
              return Transform.translate(
                offset: Offset(0, sin(_c.value * 2 * pi) * 6),
                child: Transform.rotate(
                  angle: -pi / 14,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: ShaderMask(
                        blendMode: BlendMode.srcIn,
                        shaderCallback: (r) => LinearGradient(
                          colors: [
                            base.withValues(alpha: .10),
                            base.withValues(alpha: .42),
                            base.withValues(alpha: .10),
                          ],
                          stops: [a, b, c],
                        ).createShader(r),
                        child: const Text(
                          'Bomoko Solution',
                          style: TextStyle(
                            fontSize: 54,
                            fontWeight: FontWeight.w900,
                            fontStyle: FontStyle.italic,
                            letterSpacing: 3,
                            color: Colors.white,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
