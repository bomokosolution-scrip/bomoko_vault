import 'dart:math';

import 'package:flutter/material.dart';

import '../state.dart';
import 'common.dart';
import 'generator.dart';
import 'settings.dart';
import 'history.dart';
import 'tools.dart';
import 'vault.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  final _pc = PageController();
  int _idx = 0;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  void _go(int i) {
    setState(() => _idx = i);
    _pc.animateToPage(i,
        duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final l = s.l;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final titles = [l.t('tab_gen'), l.t('tab_vault'), l.t('tab_tools'), l.t('tab_hist'), l.t('tab_settings')];

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: Text(titles[_idx],
              key: ValueKey('$_idx${s.lang}'),
              style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
        actions: [
          TextButton(
            onPressed: () => s.setLang(s.lang == 'fr' ? 'en' : 'fr'),
            child: Text(s.lang == 'fr' ? 'EN' : 'FR',
                style: const TextStyle(fontWeight: FontWeight.w800)),
          ),
          IconButton(
            onPressed: () => s.setMode(dark ? ThemeMode.light : ThemeMode.dark),
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 350),
              transitionBuilder: (c, a) =>
                  RotationTransition(turns: Tween(begin: .75, end: 1.0).animate(a),
                      child: FadeTransition(opacity: a, child: c)),
              child: Icon(
                  dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
                  key: ValueKey(dark)),
            ),
          ),
        ],
      ),
      drawer: _AppDrawer(current: _idx, onSelect: _go),
      body: PageView(
        controller: _pc,
        onPageChanged: (i) => setState(() => _idx = i),
        children: const [GeneratorPage(), VaultPage(), ToolsPage(), HistoryPage(), SettingsPage()],
      ),
      floatingActionButton: const _PulseFab(),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _idx,
        onDestinationSelected: _go,
        destinations: [
          NavigationDestination(
              icon: const Icon(Icons.password_rounded), label: l.t('tab_gen')),
          NavigationDestination(
              icon: const Icon(Icons.shield_rounded), label: l.t('tab_vault')),
          NavigationDestination(
              icon: const Icon(Icons.construction_rounded), label: l.t('tab_tools')),
          NavigationDestination(
              icon: const Icon(Icons.history_rounded), label: l.t('tab_hist')),
          NavigationDestination(
              icon: const Icon(Icons.settings_rounded),
              label: l.t('tab_settings')),
        ],
      ),
    );
  }
}

class _AppDrawer extends StatelessWidget {
  final int current;
  final ValueChanged<int> onSelect;
  const _AppDrawer({required this.current, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final l = AppScope.of(context).l;
    Widget item(IconData ic, String label, int i) => ListTile(
          leading: Icon(ic),
          title: Text(label),
          selected: current == i,
          onTap: () {
            Navigator.pop(context);
            onSelect(i);
          },
        );
    return Drawer(
      child: Column(children: [
        Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(
              20, MediaQuery.of(context).padding.top + 24, 20, 24),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFF9628), Color(0xFFBE1E28), Color(0xFF19236E)],
            ),
          ),
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AppLogo(size: 64),
            SizedBox(height: 14),
            Text('Bomoko Vault',
                style: TextStyle(
                    color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
            Text('by Bomoko Solution', style: TextStyle(color: Colors.white70)),
          ]),
        ),
        const SizedBox(height: 8),
        item(Icons.password_rounded, l.t('tab_gen'), 0),
        item(Icons.shield_rounded, l.t('tab_vault'), 1),
        item(Icons.construction_rounded, l.t('tab_tools'), 2),
        item(Icons.history_rounded, l.t('tab_hist'), 3),
        item(Icons.settings_rounded, l.t('tab_settings'), 4),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.chat_rounded, color: Color(0xFF25D366)),
          title: Text(l.t('contact')),
          onTap: () {
            Navigator.pop(context);
            openWhatsApp(context);
          },
        ),
        ListTile(
          leading: const Icon(Icons.info_outline_rounded),
          title: Text(l.t('about')),
          onTap: () {
            Navigator.pop(context);
            showAboutDialog(
              context: context,
              applicationName: 'Bomoko Vault',
              applicationVersion: '1.0.0',
              applicationIcon: const AppLogo(size: 48),
              children: [Text(l.t('about_txt')), const SizedBox(height: 8), Text(l.t('dev'))],
            );
          },
        ),
        const Spacer(),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Text('© ${DateTime.now().year} Bomoko Solution',
              style: Theme.of(context).textTheme.bodySmall),
        ),
      ]),
    );
  }
}

/// Bouton flottant WhatsApp avec onde pulsée.
class _PulseFab extends StatefulWidget {
  const _PulseFab();

  @override
  State<_PulseFab> createState() => _PulseFabState();
}

class _PulseFabState extends State<_PulseFab>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))
        ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 80,
      height: 80,
      child: Stack(alignment: Alignment.center, children: [
        AnimatedBuilder(
          animation: _c,
          builder: (_, __) => Container(
            width: 56 + 24 * _c.value,
            height: 56 + 24 * _c.value,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF25D366)
                  .withValues(alpha: .35 * (1 - _c.value)),
            ),
          ),
        ),
        FloatingActionButton(
          heroTag: 'wa',
          tooltip: 'WhatsApp',
          backgroundColor: const Color(0xFF25D366),
          foregroundColor: Colors.white,
          shape: const CircleBorder(),
          onPressed: () => openWhatsApp(context),
          child: Transform.rotate(
              angle: -pi / 12, child: const Icon(Icons.chat_rounded, size: 28)),
        ),
      ]),
    );
  }
}
