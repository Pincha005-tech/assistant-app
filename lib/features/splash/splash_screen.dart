import 'package:flutter/material.dart';

import '../../core/copy.dart';
import '../../ui/nova_logo.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key, this.showSpinner = true});

  final bool showSpinner;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: NovaBackdrop(
        child: SafeArea(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOut,
            builder: (context, value, child) {
              return Opacity(
                opacity: value,
                child: Transform.scale(scale: 0.96 + (0.04 * value), child: child),
              );
            },
            child: Column(
              children: [
                const Spacer(flex: 3),
                const NovaLogo(size: 120),
                const SizedBox(height: 18),
                const Text(
                  Copy.appName,
                  style: TextStyle(fontSize: 40, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                const Text(
                  Copy.tagline,
                  style: TextStyle(color: Color(0xFFD5D0F0), fontSize: 16),
                ),
                const SizedBox(height: 28),
                const Text(
                  Copy.slogan,
                  style: TextStyle(color: Color(0xFF9E98BE), fontSize: 14),
                ),
                const Spacer(flex: 4),
                if (showSpinner)
                  const SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(strokeWidth: 2.4),
                  ),
                const SizedBox(height: 36),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
