import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/nova_theme.dart';

/// Logo Nova : une étoile de nova à quatre branches, en orbite, avec son satellite.
/// Dessiné en code pour rester net à toutes les tailles ; même dessin que
/// l'icône de l'application Android.
class NovaLogo extends StatelessWidget {
  const NovaLogo({super.key, this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _NovaMarkPainter()),
    );
  }
}

class _NovaMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final center = Offset(s / 2, s / 2);
    final shader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [NovaColors.blue, NovaColors.violet],
    ).createShader(Offset.zero & size);
    final fill = Paint()
      ..shader = shader
      ..isAntiAlias = true;

    // Étoile à côtés concaves (astroïde généralisé).
    const pinch = 3.0;
    final r = s * 0.37;
    final star = Path();
    const steps = 240;
    for (var i = 0; i <= steps; i++) {
      final t = 2 * math.pi * i / steps;
      final c = math.cos(t);
      final n = math.sin(t);
      final x = c.sign * math.pow(c.abs(), pinch);
      final y = n.sign * math.pow(n.abs(), pinch);
      final point = Offset(center.dx + r * x, center.dy + r * y);
      i == 0 ? star.moveTo(point.dx, point.dy) : star.lineTo(point.dx, point.dy);
    }
    star.close();

    // Orbite inclinée, creusée autour de l'étoile pour qu'elle passe derrière.
    const tilt = -28 * math.pi / 180;
    final orbit = Rect.fromCenter(
      center: Offset.zero,
      width: s * 0.96,
      height: s * 0.34,
    );
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(tilt);
    canvas.saveLayer(Rect.fromLTWH(-s, -s, 2 * s, 2 * s), Paint());
    canvas.drawOval(
      orbit,
      Paint()
        ..shader = shader
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.04
        ..isAntiAlias = true,
    );
    canvas.restore();
    // Satellite sur l'orbite.
    final angle = -38 * math.pi / 180;
    final satellite = Offset(
      orbit.width / 2 * math.cos(angle),
      orbit.height / 2 * math.sin(angle),
    );
    canvas.drawCircle(satellite, s * 0.062, fill);
    canvas.restore();

    // L'étoile par-dessus, avec un liseré de la couleur du fond.
    canvas.drawPath(
      star,
      Paint()
        ..color = const Color(0xFF120A28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.05
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(star, fill);
    canvas.drawCircle(
      center,
      s * 0.052,
      Paint()..color = const Color(0xFFF5F3FF),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class NovaBackdrop extends StatelessWidget {
  const NovaBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF1A0E3A),
            Color(0xFF120A28),
            NovaColors.background,
          ],
          stops: [0, 0.42, 1],
        ),
      ),
      child: Stack(
        children: [
          const Positioned(
            top: -80,
            right: -40,
            child: _Glow(size: 220, color: Color(0x447C5CFF)),
          ),
          const Positioned(
            bottom: 40,
            left: -60,
            child: _Glow(size: 260, color: Color(0x336CB6FF)),
          ),
          child,
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      ),
    );
  }
}
