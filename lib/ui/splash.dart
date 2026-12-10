import 'package:flutter/material.dart';

import 'common.dart';

class Splash extends StatefulWidget {
  const Splash({super.key});

  @override
  State<Splash> createState() => _SplashState();
}

class _SplashState extends State<Splash> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2000))
        ..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final logo = CurvedAnimation(
        parent: _c, curve: const Interval(0, .55, curve: Curves.elasticOut));
    final text = CurvedAnimation(
        parent: _c, curve: const Interval(.4, .85, curve: Curves.easeOutCubic));
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ScaleTransition(scale: logo, child: const AppLogo(size: 120)),
            const SizedBox(height: 28),
            FadeTransition(
              opacity: text,
              child: SlideTransition(
                position: Tween(begin: const Offset(0, .6), end: Offset.zero)
                    .animate(text),
                child: Column(children: [
                  const Text('Bomoko Solution',
                      style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.5)),
                  const SizedBox(height: 6),
                  Text('Vault • Password Manager',
                      style: TextStyle(
                          letterSpacing: 2,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: .7))),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
