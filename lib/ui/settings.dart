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
        if (s.online && s.licensed) ...[
          FadeSlide(
            index: 1,
            child: _Profile(s),
          ),
          const SizedBox(height: 16),
        ],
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


class _Profile extends StatelessWidget {
  final AppState s;
  const _Profile(this.s);

  Widget _row(IconData i, String k, String v, {Color? c}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [
          Icon(i, size: 22, color: const Color(0xFF42A5F5)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(k, style: const TextStyle(fontSize: 12)),
              Text(v, style: TextStyle(fontWeight: FontWeight.w700, color: c)),
            ]),
          ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final l = s.l;
    final lic = s.myLicense;
    return GlassCard(
      child: Column(children: [
        const AppLogo(size: 60),
        const SizedBox(height: 8),
        const Text('Bomoko Vault', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        const Divider(height: 24),
        _row(Icons.person_rounded, l.tr('Nom', 'Name'),
            (lic == null || lic.name.isEmpty) ? '—' : lic.name),
        _row(Icons.info_outline_rounded, 'Secure ID', s.deviceId),
        _row(Icons.workspace_premium_rounded, 'VIP',
            lic == null ? '—' : (lic.exp.isEmpty ? 'Lifetime' : lic.exp),
            c: const Color(0xFFFFB300)),
        _row(Icons.verified_rounded, l.tr('Statut', 'Status'), l.tr('Actif', 'Active'),
            c: const Color(0xFF66BB6A)),
        const SizedBox(height: 8),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(44)),
          onPressed: s.refresh,
          icon: const Icon(Icons.refresh_rounded),
          label: const Text('Refresh'),
        ),
        TextButton(onPressed: s.logout, child: Text(l.t('logout'))),
      ]),
    );
  }
}
