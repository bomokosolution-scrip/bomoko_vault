import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../state.dart';
import 'common.dart';
import 'shell.dart';

/// Porte d'entrée : chargement → maintenance → connexion (licence) → application.
/// Gère aussi mises à jour et toasts en ligne.
class Gate extends StatefulWidget {
  const Gate({super.key});

  @override
  State<Gate> createState() => _GateState();
}

class _GateState extends State<Gate> with WidgetsBindingObserver {
  Timer? _t;
  bool _dlg = false, _updShown = false, _agreeShown = false;

  AppState get _s => context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _t = Timer.periodic(const Duration(minutes: 5), (_) => _s.refresh());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState st) {
    if (st == AppLifecycleState.resumed) _s.refresh();
  }

  @override
  void dispose() {
    _t?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _events(AppState s) {
    if (!mounted) return;
    if (!s.agreed) {
      if (!_agreeShown) {
        _agreeShown = true;
        final l = s.l;
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (d) => PopScope(
            canPop: false,
            child: AlertDialog(
              title: const Text('Agreement'),
              content: SingleChildScrollView(
                child: Text(l.tr(
                    '【 Bienvenue sur Bomoko Vault 】\n\nCette application est développée par Bomoko Solution. Vos mots de passe sont chiffrés et stockés uniquement sur votre appareil.\n\nLes outils Smali (Toast, Dialog, Notification) sont destinés à vos propres applications ou à celles que vous avez le droit de modifier.\n\nEn continuant, vous acceptez ces conditions.',
                    '【 Welcome to Bomoko Vault 】\n\nThis app is developed by Bomoko Solution. Your passwords are encrypted and stored only on your device.\n\nThe Smali tools (Toast, Dialog, Notification) are meant for your own apps or apps you are allowed to modify.\n\nBy continuing you accept these terms.')),
              ),
              actions: [
                TextButton(
                    onPressed: () => SystemNavigator.pop(),
                    child: Text(l.tr('ANNULER', 'CANCEL'))),
                TextButton(
                    onPressed: () {
                      s.agree();
                      Navigator.pop(d);
                    },
                    child: Text(l.tr('J\'ACCEPTE', 'AGREE'))),
              ],
            ),
          ),
        );
      }
      return;
    }
    final t = s.consumePendingToast();
    if (t != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 8),
        content: Row(children: [
          const Icon(Icons.campaign_rounded),
          const SizedBox(width: 10),
          Expanded(child: Text(t)),
        ]),
        action: SnackBarAction(label: 'OK', onPressed: () {}),
      ));
    }
    if (s.updateAvailable && !_dlg && (s.updateForced || !_updShown)) {
      _dlg = true;
      _updShown = true;
      showDialog(
        context: context,
        barrierDismissible: !s.updateForced,
        builder: (_) => const _UpdateDialog(),
      ).then((_) => _dlg = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    int kind;
    Widget body;
    if (!s.fetched) {
      kind = 0;
      body = const Scaffold(
          backgroundColor: Colors.transparent,
          body: Center(child: CircularProgressIndicator()));
    } else if (s.blocked) {
      kind = 1;
      body = const _Maintenance();
    } else if (s.needsLogin) {
      kind = 2;
      body = const LoginPage();
    } else {
      kind = 3;
      body = const Shell();
      WidgetsBinding.instance.addPostFrameCallback((_) => _events(s));
    }
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      child: KeyedSubtree(key: ValueKey(kind), child: body),
    );
  }
}

class _UpdateDialog extends StatelessWidget {
  const _UpdateDialog();

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final l = s.l;
    final forced = s.updateForced;
    return PopScope(
      canPop: !forced,
      child: AlertDialog(
        icon: const Icon(Icons.system_update_rounded, size: 36),
        title: Text('${l.t('upd_title')} ${s.config?.versionName ?? ''}'),
        content: SingleChildScrollView(child: Text(s.config?.message ?? '')),
        actions: [
          if (!forced)
            TextButton(
                onPressed: () => Navigator.pop(context), child: Text(l.t('later'))),
          FilledButton.icon(
            icon: const Icon(Icons.download_rounded),
            label: Text(l.t('upd_btn')),
            onPressed: () async {
              final u = s.apkUrlForDevice;
              if (u.isNotEmpty) {
                await launchUrl(Uri.parse(u), mode: LaunchMode.externalApplication);
              }
            },
          ),
        ],
      ),
    );
  }
}

class _Maintenance extends StatelessWidget {
  const _Maintenance();

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final l = s.l;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const AppLogo(size: 90),
            const SizedBox(height: 20),
            Text(l.t('maint'),
                style: Theme.of(context)
                    .textTheme
                    .titleLarge
                    ?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            Text(s.config?.maintenanceMsg ?? '', textAlign: TextAlign.center),
            const SizedBox(height: 20),
            FilledButton.icon(
                onPressed: s.refresh,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(l.t('retry'))),
          ]),
        ),
      ),
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _c = TextEditingController();
  bool _busy = false;
  String? _err;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final s = AppScope.of(context);
    setState(() {
      _busy = true;
      _err = null;
    });
    final e = await s.login(_c.text);
    if (mounted) {
      setState(() {
        _busy = false;
        _err = e;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context);
    final l = s.l;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(children: [
              const AppLogo(size: 84),
              const SizedBox(height: 14),
              Text('Bomoko Vault',
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800)),
              const SizedBox(height: 18),
              GlassCard(
                child: Column(children: [
                  if (s.offline)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(children: [
                        const Icon(Icons.wifi_off_rounded, size: 18),
                        const SizedBox(width: 8),
                        Expanded(child: Text(l.t('e_offline'))),
                        TextButton(onPressed: s.refresh, child: Text(l.t('retry'))),
                      ]),
                    ),
                  TextField(
                    controller: _c,
                    textCapitalization: TextCapitalization.characters,
                    decoration: InputDecoration(
                        labelText: l.t('lic_hint'),
                        prefixIcon: const Icon(Icons.vpn_key_rounded),
                        border: const OutlineInputBorder()),
                  ),
                  if (_err != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(l.t(_err!),
                          style: const TextStyle(color: Colors.redAccent)),
                    ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFFF7043),
                          padding: const EdgeInsets.symmetric(vertical: 14)),
                      onPressed: _busy ? null : _login,
                      child: _busy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : Text(l.t('lic_login')),
                    ),
                  ),
                  const Divider(height: 28),
                  Row(children: [
                    Expanded(
                        child: Text('${l.t('lic_dev')}\n${s.deviceId}',
                            style: const TextStyle(
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.w700))),
                    IconButton(
                        icon: const Icon(Icons.copy_rounded),
                        onPressed: () =>
                            Clipboard.setData(ClipboardData(text: s.deviceId))),
                  ]),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.chat_rounded, color: Color(0xFF25D366)),
                      label: Text(l.t('lic_req')),
                      onPressed: () => openWhatsApp(context,
                          text:
                              'Bomoko Vault - ${l.t('lic_req')}\nID: ${s.deviceId}'),
                    ),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
