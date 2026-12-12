import 'dart:convert';

import 'package:http/http.dart' as http;

class GitHubApi {
  final String token, owner, repo, branch;
  GitHubApi(
      {required this.token,
      required this.owner,
      required this.repo,
      this.branch = 'main'});

  static Map<String, String> _hdr(String t) => {
        'Authorization': 'Bearer $t',
        'Accept': 'application/vnd.github+json',
      };
  Map<String, String> get _h => _hdr(token);
  static Uri _u(String p) => Uri.parse('https://api.github.com$p');

  /// Crée un dépôt (ou renvoie l'existant). Retourne le JSON GitHub du dépôt.
  static Future<Map<String, dynamic>> createRepo(String token, String name,
      {required bool private}) async {
    final r = await http.post(_u('/user/repos'),
        headers: _hdr(token),
        body: jsonEncode({
          'name': name,
          'private': private,
          'auto_init': true,
          'description': 'Bomoko Vault'
        }));
    if (r.statusCode == 201) return jsonDecode(r.body);
    if (r.statusCode == 422) {
      final u = await http.get(_u('/user'), headers: _hdr(token));
      final login = jsonDecode(u.body)['login'];
      final e = await http.get(_u('/repos/$login/$name'), headers: _hdr(token));
      if (e.statusCode == 200) return jsonDecode(e.body);
    }
    throw Exception('Création du dépôt $name : HTTP ${r.statusCode}');
  }

  Future<void> putFile(String path, List<int> bytes, String message) async {
    final api = _u('/repos/$owner/$repo/contents/$path');
    String? sha;
    final g = await http.get(api.replace(queryParameters: {'ref': branch}),
        headers: _h);
    if (g.statusCode == 200) sha = jsonDecode(g.body)['sha'] as String?;
    final r = await http.put(api,
        headers: _h,
        body: jsonEncode({
          'message': message,
          'content': base64Encode(bytes),
          'branch': branch,
          if (sha != null) 'sha': sha,
        }));
    if (r.statusCode >= 300) throw Exception('GitHub ${r.statusCode} : $path');
  }

  String rawUrl(String path) =>
      'https://raw.githubusercontent.com/$owner/$repo/$branch/$path';

  /// Crée ou met à jour une variable Actions (ex: CONFIG_URL).
  Future<void> setVariable(String name, String value) async {
    final base = '/repos/$owner/$repo/actions/variables';
    final body = jsonEncode({'name': name, 'value': value});
    final r = await http.patch(_u('$base/$name'), headers: _h, body: body);
    if (r.statusCode == 404) {
      final c = await http.post(_u(base), headers: _h, body: body);
      if (c.statusCode >= 300) throw Exception('Variable : HTTP ${c.statusCode}');
    } else if (r.statusCode >= 300) {
      throw Exception('Variable : HTTP ${r.statusCode}');
    }
  }

  Future<void> dispatchBuild() async {
    final r = await http.post(
        _u('/repos/$owner/$repo/actions/workflows/build.yml/dispatches'),
        headers: _h,
        body: jsonEncode({'ref': branch}));
    if (r.statusCode >= 300) throw Exception('Build : HTTP ${r.statusCode}');
  }

  Future<Map<String, dynamic>?> latestRun() async {
    final r = await http.get(
        _u('/repos/$owner/$repo/actions/runs?per_page=1'),
        headers: _h);
    if (r.statusCode != 200) return null;
    final l = jsonDecode(r.body)['workflow_runs'] as List;
    return l.isEmpty ? null : Map<String, dynamic>.from(l.first);
  }
}
