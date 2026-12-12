import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../state.dart';
import 'admin.dart';

const kWhatsApp = '243891989036';

class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const GlassCard(
      {super.key, required this.child, this.padding = const EdgeInsets.all(18)});

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: dark
            ? Colors.black.withValues(alpha: .38)
            : Colors.white.withValues(alpha: .66),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withValues(alpha: dark ? .16 : .5)),
      ),
      child: child,
    );
  }
}

/// Apparition progressive (fondu + glissement), décalée selon l'index.
class FadeSlide extends StatelessWidget {
  final int index;
  final Widget child;
  const FadeSlide({super.key, this.index = 0, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + (index > 8 ? 8 : index) * 70),
      curve: Curves.easeOutCubic,
      builder: (_, v, c) => Opacity(
        opacity: v.clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset(0, 26 * (1 - v)), child: c),
      ),
      child: child,
    );
  }
}

class AppLogo extends StatelessWidget {
  final double size;
  const AppLogo({super.key, this.size = 56});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onLongPress: () => openAdmin(context),
      child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFF9628), Color(0xFFBE1E28), Color(0xFF19236E)],
        ),
        boxShadow: [
          BoxShadow(
              color: const Color(0xFFFF7043).withValues(alpha: .5),
              blurRadius: size * .4)
        ],
      ),
      child: Icon(Icons.lock_rounded, color: Colors.white, size: size * .5),
    ));
  }
}

Future<void> openWhatsApp(BuildContext context, {String? text}) async {
  final s = AppScope.of(context);
  final uri = Uri.parse(
      'https://wa.me/$kWhatsApp?text=${Uri.encodeComponent(text ?? s.l.t('wa_msg'))}');
  var ok = false;
  try {
    ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok && context.mounted) snack(context, s.l.t('wa_fail'));
}
