import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../firebase_backend.dart';
import '../remote.dart';
import '../state.dart';
import 'common.dart';

/// Onglet "Firebase" du panneau admin : config temps réel, licences, toast —
/// tout est écrit directement dans Firestore, sans étape de "publication" manuelle.
class FirebaseAdminTab extends StatefulWidget {
  const FirebaseAdminTab({super.key});

  @override
  State<FirebaseAdminTab> createState() => _FirebaseAdminTabState();
}

class _FirebaseAdminTabState extends State<FirebaseAdminTab> {
  final _fb = FirebaseBackend();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  bool _busy = false;
  String? _err;

  @override
  void dispose() {
    _email.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _go(Future<String?> Function() f) async {
    setState(() {
      _busy = true;
      _err = null;
    });
    final e = await f();
    if (mounted) setState(() {
      _busy = false;
      _err = e;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_fb.isAdminSignedIn) {
      return ListView(padding: const EdgeInsets.all(16), children: [
        const Text(
            'Connexion administrateur Firebase. La toute première fois, créez le compte, '
            'puis ajoutez son UID (affiché après connexion) dans la collection "admins" '
            'depuis la console Firebase — une seule fois, pour des raisons de sécurité. '
            'Ensuite tout se fait depuis l\'application.',
            style: TextStyle(fontSize: 12)),
        const SizedBox(height: 14),
        TextField(
            controller: _email,
            decoration: const InputDecoration(labelText: 'E-mail', border: OutlineInputBorder())),
        const SizedBox(height: 10),
        TextField(
            controller: _pass,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Mot de passe', border: OutlineInputBorder())),
        if (_err != null)
          Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(_err!, style: const TextStyle(color: Colors.redAccent))),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
            child: OutlinedButton(
              onPressed: _busy ? null : () => _go(() => _fb.adminSignIn(_email.text.trim(), _pass.text)),
              child: const Text('Se connecter'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton(
              onPressed: _busy ? null : () => _go(() => _fb.adminSignUp(_email.text.trim(), _pass.text)),
              child: const Text('Créer le compte'),
            ),
          ),
        ]),
      ]);
    }

    return DefaultTabController(
      length: 3,
      child: Column(children: [
        Material(
          color: Colors.transparent,
          child: Column(children: [
            ListTile(
              dense: true,
              title: Text(_fb.adminUser!.email ?? ''),
              subtitle: SelectableText('UID: ${_fb.adminUser!.uid}', style: const TextStyle(fontSize: 11)),
              trailing: TextButton(onPressed: () => _fb.adminSignOut().then((_) => setState(() {})), child: const Text('Déconnexion')),
            ),
            const TabBar(tabs: [
              Tab(text: 'Config'),
              Tab(text: 'Licences'),
              Tab(text: 'Toast'),
            ]),
          ]),
        ),
        Expanded(
          child: TabBarView(children: [
            _ConfigTab(_fb),
            _LicensesTab(_fb),
            _ToastTab(_fb),
          ]),
        ),
      ]),
    );
  }
}

class _ConfigTab extends StatefulWidget {
  final FirebaseBackend fb;
  const _ConfigTab(this.fb);

  @override
  State<_ConfigTab> createState() => _ConfigTabState();
}

class _ConfigTabState extends State<_ConfigTab> {
  RemoteConfig? _d;
  bool _saving = false;

  Widget _tf(String label, String v, ValueChanged<String> on, {int lines = 1}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextFormField(
          key: ValueKey('$label${_d.hashCode}'),
          initialValue: v,
          onChanged: on,
          minLines: lines,
          maxLines: lines,
          decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), isDense: true),
        ),
      );

  Future<void> _save() async {
    setState(() => _saving = true);
    await widget.fb.saveConfig(_d!);
    if (mounted) {
      setState(() => _saving = false);
      snack(context, 'Enregistré en direct ✔');
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<RemoteConfig>(
      stream: widget.fb.watchConfig(),
      builder: (context, snap) {
        _d ??= snap.data ?? RemoteConfig();
        if (snap.hasData && _d == null) _d = snap.data;
        final d = _d!;
        return ListView(padding: const EdgeInsets.all(16), children: [
          _tf('version_code', '${d.versionCode}', (v) => d.versionCode = int.tryParse(v) ?? 0),
          _tf('version_name', d.versionName, (v) => d.versionName = v),
          _tf('min_version_code', '${d.minVersionCode}', (v) => d.minVersionCode = int.tryParse(v) ?? 0),
          SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Mise à jour obligatoire (force)'),
              value: d.force,
              onChanged: (v) => setState(() => d.force = v)),
          _tf('apk_url', d.apkUrl, (v) => d.apkUrl = v),
          _tf('apk_url_android7', d.apkUrl7, (v) => d.apkUrl7 = v),
          _tf('apk_url_android8plus', d.apkUrl8, (v) => d.apkUrl8 = v),
          _tf('message', d.message, (v) => d.message = v, lines: 3),
          const Divider(),
          SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Licence obligatoire'),
              value: d.licenseRequired,
              onChanged: (v) => setState(() => d.licenseRequired = v)),
          SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Mode maintenance'),
              value: d.maintenance,
              onChanged: (v) => setState(() => d.maintenance = v)),
          _tf('Message de maintenance', d.maintenanceMsg, (v) => d.maintenanceMsg = v, lines: 2),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _saving ? null : _save,
            icon: const Icon(Icons.cloud_done_rounded),
            label: const Text('Enregistrer (effet immédiat sur toutes les apps)'),
          ),
        ]);
      },
    );
  }
}

class _LicensesTab extends StatelessWidget {
  final FirebaseBackend fb;
  const _LicensesTab(this.fb);

  String _genKey() {
    const a = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final r = Random.secure();
    String g() => List.generate(4, (_) => a[r.nextInt(a.length)]).join();
    return '${g()}-${g()}-${g()}-${g()}';
  }

  Future<void> _create(BuildContext context) async {
    final name = TextEditingController();
    final days = TextEditingController(text: '30');
    InputDecoration dec(String l) => InputDecoration(labelText: l, border: const OutlineInputBorder(), isDense: true);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Nouvelle licence'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, decoration: dec('Client')),
          const SizedBox(height: 10),
          TextField(controller: days, keyboardType: TextInputType.number, decoration: dec('Durée (jours, 0 = illimitée)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annuler')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Créer')),
        ],
      ),
    );
    if (ok != true) return;
    final key = _genKey();
    final n = int.tryParse(days.text) ?? 0;
    final exp = n > 0 ? DateTime.now().add(Duration(days: n)).toIso8601String().substring(0, 10) : '';
    await fb.createLicense(keyHash(key), License(k: keyHash(key), name: name.text.trim(), exp: exp));
    if (!context.mounted) return;
    await showDialog(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Clé créée — disponible immédiatement'),
        content: SelectableText(key,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 22, fontWeight: FontWeight.w800)),
        actions: [
          TextButton(onPressed: () => Clipboard.setData(ClipboardData(text: key)), child: const Text('Copier')),
          FilledButton(onPressed: () => Navigator.pop(c), child: const Text('OK')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(12),
        child: FilledButton.icon(
          onPressed: () => _create(context),
          icon: const Icon(Icons.add_rounded),
          label: const Text('Nouvelle licence'),
        ),
      ),
      Expanded(
        child: StreamBuilder<List<License>>(
          stream: fb.watchLicenses(),
          builder: (context, snap) {
            final list = snap.data ?? [];
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
              itemCount: list.length,
              itemBuilder: (_, i) {
                final lic = list[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: GlassCard(
                    padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(lic.name.isEmpty ? 'Sans nom' : lic.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                          Text(
                              'Appareil: ${lic.d.isEmpty ? '— (en attente)' : lic.d}\n'
                              'Exp: ${lic.exp.isEmpty ? 'illimitée' : lic.exp}${lic.expired ? ' (expirée)' : ''}',
                              style: const TextStyle(fontSize: 12)),
                        ]),
                      ),
                      Switch(value: lic.active, onChanged: (v) => fb.updateLicense(lic.k, {'active': v})),
                      if (lic.d.isNotEmpty)
                        IconButton(
                          tooltip: 'Détacher l\'appareil',
                          icon: const Icon(Icons.phonelink_erase_rounded),
                          onPressed: () => fb.updateLicense(lic.k, {'deviceId': ''}),
                        ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
                        onPressed: () => fb.deleteLicense(lic.k),
                      ),
                    ]),
                  ),
                );
              },
            );
          },
        ),
      ),
    ]);
  }
}

class _ToastTab extends StatefulWidget {
  final FirebaseBackend fb;
  const _ToastTab(this.fb);

  @override
  State<_ToastTab> createState() => _ToastTabState();
}

class _ToastTabState extends State<_ToastTab> {
  final _fr = TextEditingController();
  final _en = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _fr.dispose();
    _en.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Text(
          'Ce message apparaît instantanément dans les applications ouvertes (listes en temps réel Firestore). '
          'Pour une vraie notification système quand l\'application est fermée, il faut un serveur (Cloud Function) '
          'déployé une fois avec vos identifiants — je peux vous guider si vous le souhaitez.',
          style: TextStyle(fontSize: 12)),
      const SizedBox(height: 14),
      TextField(controller: _fr, maxLines: 3, decoration: const InputDecoration(labelText: 'Message (FR)', border: OutlineInputBorder())),
      const SizedBox(height: 10),
      TextField(controller: _en, maxLines: 3, decoration: const InputDecoration(labelText: 'Message (EN)', border: OutlineInputBorder())),
      const SizedBox(height: 14),
      FilledButton.icon(
        onPressed: _busy
            ? null
            : () async {
                setState(() => _busy = true);
                await widget.fb.pushToast(fr: _fr.text.trim(), en: _en.text.trim());
                if (mounted) {
                  setState(() => _busy = false);
                  snack(context, 'Envoyé instantanément ✔');
                }
              },
        icon: const Icon(Icons.campaign_rounded),
        label: const Text('Envoyer maintenant'),
      ),
    ]);
  }
}
