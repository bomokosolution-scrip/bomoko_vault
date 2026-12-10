import 'package:flutter/material.dart';

import '../state.dart';
import 'common.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final l = s.l;
    final title = Theme.of(context).textTheme.titleMedium;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
      children: [
        FadeSlide(
          index: 0,
          child: GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.t('theme'), style: title),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<ThemeMode>(
                  showSelectedIcon: false,
                  selected: {s.mode},
                  onSelectionChanged: (v) => s.setMode(v.first),
                  segments: [
                    ButtonSegment(
                        value: ThemeMode.light,
                        icon: const Icon(Icons.light_mode_rounded),
                        label: Text(l.t('light'))),
                    ButtonSegment(
                        value: ThemeMode.dark,
                        icon: const Icon(Icons.dark_mode_rounded),
                        label: Text(l.t('dark'))),
                    ButtonSegment(
                        value: ThemeMode.system,
                        icon: const Icon(Icons.brightness_auto_rounded),
                        label: Text(l.t('auto'))),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text(l.t('language'), style: title),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<String>(
                  showSelectedIcon: false,
                  selected: {s.lang},
                  onSelectionChanged: (v) => s.setLang(v.first),
                  segments: const [
                    ButtonSegment(value: 'fr', label: Text('🇫🇷  Français')),
                    ButtonSegment(value: 'en', label: Text('🇬🇧  English')),
                  ],
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        FadeSlide(
          index: 1,
          child: GlassCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(l.t('contact'), style: title),
              const SizedBox(height: 4),
              Text(l.t('contact_sub')),
              const SizedBox(height: 12),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF25D366),
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(48)),
                onPressed: () => openWhatsApp(context),
                icon: const Icon(Icons.chat_rounded),
                label: const Text('WhatsApp +243 891 989 036'),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 16),
        FadeSlide(
          index: 2,
          child: GlassCard(
            child: Row(children: [
              const AppLogo(size: 52),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Bomoko Vault  v1.0.0', style: title),
                  const SizedBox(height: 4),
                  Text(l.t('about_txt')),
                  const SizedBox(height: 6),
                  Text(l.t('dev'),
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ]),
              ),
            ]),
          ),
        ),
      ],
    );
  }
}
