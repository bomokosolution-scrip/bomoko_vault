import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:url_launcher/url_launcher.dart';

import '../github.dart';
import 'common.dart';

/// Crée le dépôt, y envoie les sources du projet et pilote les builds GitHub
/// Actions. La configuration (licences, version, toast) est gérée en direct
/// dans l'onglet Firebase : ce dépôt ne sert qu'à produire et héberger l'APK.
class GitHubTab extends StatefulWidget {
  const GitHubTab({super.key});

  @override
  State<GitHubTab> createState() => _GitHubTabState();
}

class _GitHubTabState extends State<GitHubTab> {
  final _store = const FlutterSecureStorage();
  static const _defs = {
    'token': '',
    'owner': '',
    'repo': 'bomoko-vault',
    'branch': 'main',
  };
  static const _labels = {
    'token': 'Token GitHub (classic : repo + workflow)',
    'owner': 'Propriétaire (auto après création)',
    'repo': 'Dépôt du projet (privé)',
    'branch': 'Branche',
  };
  final _c = {for (final k in _defs.keys) k: TextEditingController()};
  final _log = <String>[];
  bool _busy = false;
  String? _runUrl;

  String t(String k) => _c[k]!.text.trim();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    for (final k in _defs.keys) {
      _c[k]!.text = await _store.read(key: 'adm_gh2_$k') ?? _defs[k]!;
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  GitHubApi _api(String repo) => GitHubApi(
      token: t('token'), owner: t('owner'), repo: repo, branch: t('branch'));

  void _l(String m) {
    if (mounted) setState(() => _log.add(m));
  }

  Future<void> _run(Future<void> Function() f) async {
    setState(() => _busy = true);
    try {
      await f();
    } catch (e) {
      _l('✖ $e');
    }
    for (final k in _defs.keys) {
      await _store.write(key: 'adm_gh2_$k', value: t(k));
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _createAndPush() => _run(() async {
        final p = await GitHubApi.createRepo(t('token'), t('repo'), private: true);
        _c['owner']!.text = '${p['owner']['login']}';
        _c['branch']!.text = '${p['default_branch'] ?? 'main'}';
        _l('✔ Dépôt projet : ${p['full_name']}');
        await Future.delayed(const Duration(seconds: 2));
        final data = await rootBundle.load('assets/project_src.zip');
        final files = ZipDecoder()
            .decodeBytes(data.buffer.asUint8List())
            .files
            .where((f) => f.isFile)
            .toList();
        final api = _api(t('repo'));
        for (var i = 0; i < files.length; i++) {
          await api.putFile(
              files[i].name, files[i].content as List<int>, 'Add ${files[i].name}');
          if (i % 6 == 0) _l('… ${i + 1}/${files.length}');
        }
        _l('✔ ${files.length} fichiers envoyés. Un build démarre automatiquement.');
      });

  Future<void> _build() => _run(() async {
        await _api(t('repo')).dispatchBuild();
        _l('✔ Build lancé');
      });

  Future<void> _status() => _run(() async {
        final r = await _api(t('repo')).latestRun();
        if (r == null) {
          _l('Aucun build');
          return;
        }
        _runUrl = r['html_url'] as String?;
        _l('Build : ${r['status']} / ${r['conclusion'] ?? 'en cours'}');
      });

  @override
  Widget build(BuildContext context) {
    Widget btn(String label, IconData ic, VoidCallback f) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(46)),
              onPressed: _busy ? null : f,
              icon: Icon(ic),
              label: Text(label)),
        );
    return ListView(padding: const EdgeInsets.all(16), children: [
      for (final k in _defs.keys)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: TextField(
            controller: _c[k],
            obscureText: k == 'token',
            decoration: InputDecoration(
                labelText: _labels[k],
                border: const OutlineInputBorder(),
                isDense: true),
          ),
        ),
      const Text(
          'La configuration (licences, version, toast) se gère en direct dans l\'onglet Firebase. '
          'Ici, on crée le dépôt, on y envoie le projet et on lance la compilation de l\'APK.',
          style: TextStyle(fontSize: 12)),
      const SizedBox(height: 12),
      btn('1. Créer le dépôt + envoyer le projet', Icons.rocket_launch_rounded,
          _createAndPush),
      btn('2. Lancer le build', Icons.build_rounded, _build),
      btn('Statut du dernier build', Icons.info_outline_rounded, _status),
      if (_runUrl != null)
        Wrap(children: [
          TextButton(
              onPressed: () =>
                  launchUrl(Uri.parse(_runUrl!), mode: LaunchMode.externalApplication),
              child: const Text('Ouvrir le build (télécharger l\'APK)')),
          TextButton(
              onPressed: () => Clipboard.setData(ClipboardData(text: _runUrl!)),
              child: const Text('Copier le lien')),
        ]),
      if (_busy) const LinearProgressIndicator(),
      if (_log.isNotEmpty)
        GlassCard(child: SelectableText(_log.join('\n'), style: const TextStyle(fontSize: 12))),
    ]);
  }
}
