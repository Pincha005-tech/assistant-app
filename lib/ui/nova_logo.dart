import 'package:flutter/material.dart';

import '../theme/nova_theme.dart';

class NovaLogo extends StatelessWidget {
  const NovaLogo({super.key, this.size = 96});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ShaderMask(
            shaderCallback: (bounds) {
              return const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [NovaColors.blue, NovaColors.primary, NovaColors.violet],
              ).createShader(bounds);
            },
            child: Text(
              'A',
              style: TextStyle(
                fontSize: size * 0.72,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                height: 1,
              ),
            ),
          ),
          Positioned(
            top: size * 0.08,
            right: size * 0.08,
            child: Icon(
              Icons.auto_awesome,
              size: size * 0.18,
              color: const Color(0xFFE7F1FF),
            ),
          ),
        ],
      ),
    );
  }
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
