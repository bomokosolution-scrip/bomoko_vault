import 'dart:async';
import 'dart:convert';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:android_id/android_id.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'firebase_backend.dart';
import 'l10n.dart';
import 'remote.dart';

class Entry {
  final String id;
  final String title, username, password, note;
  final int ts;
  const Entry({
    required this.id,
    required this.title,
    required this.username,
    required this.password,
    required this.note,
    required this.ts,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'username': username,
        'password': password,
        'note': note,
        'ts': ts,
      };

  factory Entry.fromJson(Map<String, dynamic> j) => Entry(
        id: j['id'] as String,
        title: (j['title'] ?? '') as String,
        username: (j['username'] ?? '') as String,
        password: (j['password'] ?? '') as String,
        note: (j['note'] ?? '') as String,
        ts: (j['ts'] ?? 0) as int,
      );
}

class HistItem {
  final String pwd;
  final int ts;
  const HistItem(this.pwd, this.ts);
}

class AppState extends ChangeNotifier {
  List<HistItem> history = [];
  ThemeMode mode = ThemeMode.dark;
  String lang = 'fr';
  List<Entry> entries = [];

  final _secure = const FlutterSecureStorage();
  SharedPreferences? _prefs;

  L get l => L(lang == 'fr');

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final device = PlatformDispatcher.instance.locale.languageCode;
    lang = _prefs!.getString('lang') ?? (device == 'en' ? 'en' : 'fr');
    final m = _prefs!.getInt('mode') ?? ThemeMode.dark.index;
    mode = ThemeMode.values[m.clamp(0, 2).toInt()];
    try {
      final raw = await _secure.read(key: 'vault');
      if (raw != null) {
        entries = (jsonDecode(raw) as List)
            .map((e) => Entry.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      }
    } catch (_) {
      entries = [];
    }
    try {
      final h = await _secure.read(key: 'history');
      if (h != null) {
        history = (jsonDecode(h) as List)
            .map((e) => HistItem(e['p'] as String, e['t'] as int))
            .toList();
      }
    } catch (_) {
      history = [];
    }
    notifyListeners();
  }

  void setMode(ThemeMode m) {
    mode = m;
    _prefs?.setInt('mode', m.index);
    notifyListeners();
  }

  void setLang(String v) {
    lang = v;
    _prefs?.setString('lang', v);
    notifyListeners();
  }

  Future<void> upsert(Entry e) async {
    final i = entries.indexWhere((x) => x.id == e.id);
    if (i >= 0) {
      entries[i] = e;
    } else {
      entries.insert(0, e);
    }
    notifyListeners();
    await _persist();
  }

  Future<void> remove(String id) async {
    entries.removeWhere((e) => e.id == id);
    notifyListeners();
    await _persist();
  }

  // ---------- En ligne : Firebase (config, licence, mise à jour, toast) ----------
  final _fb = FirebaseBackend();
  StreamSubscription<RemoteConfig>? _cfgSub;
  RemoteConfig? config;
  License? myLicense;
  String deviceId = '';
  bool licensed = false, fetched = false, offline = false;
  int currentCode = 0, sdk = 30;
  String currentName = '';

  bool get online => true;
  bool get blocked => config?.maintenance ?? false;
  bool get needsLogin => (config?.licenseRequired ?? true) && !licensed;
  bool get updateAvailable =>
      config != null &&
      (config!.versionCode > currentCode || config!.minVersionCode > currentCode);
  bool get updateForced =>
      updateAvailable &&
      (config!.minVersionCode > currentCode ||
          (config!.force && config!.versionCode > currentCode));
  String get apkUrlForDevice {
    final c = config;
    if (c == null) return '';
    if (sdk < 26 && c.apkUrl7.isNotEmpty) return c.apkUrl7;
    if (c.apkUrl8.isNotEmpty) return c.apkUrl8;
    return c.apkUrl;
  }

  Future<void> initOnline() async {
    try {
      final pi = await PackageInfo.fromPlatform();
      currentCode = int.tryParse(pi.buildNumber) ?? 0;
      currentName = pi.version;
    } catch (_) {}
    try {
      sdk = (await DeviceInfoPlugin().androidInfo).version.sdkInt;
    } catch (_) {}
    try {
      final id = await AndroidId().getId();
      deviceId = sha('dev|${id ?? ''}').substring(0, 16).toUpperCase();
    } catch (_) {
      deviceId = sha('fallback').substring(0, 16).toUpperCase();
    }
    final cached = _prefs?.getString('cfg_cache');
    if (cached != null) {
      try {
        config = RemoteConfig.fromJson(jsonDecode(cached));
      } catch (_) {}
    }
    // Abonnement temps réel : tout changement fait par l'admin (config, toast)
    // arrive instantanément, sans sondage ni republication manuelle.
    _cfgSub = _fb.watchConfig().listen((c) {
      config = c;
      offline = false;
      _prefs?.setString('cfg_cache', jsonEncode(c.toJson()));
      _revalidate();
      final t = takeToast();
      if (t != null) _pendingToast = t;
      fetched = true;
      notifyListeners();
    }, onError: (_) {
      offline = true;
      fetched = true;
      notifyListeners();
    });
  }

  String? _pendingToast;

  Future<void> refresh() async {
    try {
      config = await _fb.fetchConfig();
      offline = false;
      _prefs?.setString('cfg_cache', jsonEncode(config!.toJson()));
    } catch (_) {
      offline = true;
    }
    await _revalidate();
    fetched = true;
    notifyListeners();
  }

  Future<void> _revalidate() async {
    final hash = _prefs?.getString('lic_hash');
    if (hash == null) {
      licensed = false;
      return;
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    if (!offline) {
      try {
        final lic = await _fb.getLicense(hash, isHash: true);
        myLicense = lic;
        licensed = lic != null &&
            lic.active &&
            !lic.expired &&
            lic.d.toUpperCase() == deviceId.toUpperCase();
        if (licensed) _prefs?.setInt('lic_ok', now);
      } catch (_) {
        licensed = now - (_prefs?.getInt('lic_ok') ?? 0) < 7 * 86400000;
      }
    } else {
      licensed = now - (_prefs?.getInt('lic_ok') ?? 0) < 7 * 86400000;
    }
  }

  Future<String?> login(String key) async {
    final r = await _fb.loginWithKey(key, deviceId);
    if (r != null) return r;
    _prefs?.setString('lic_hash', keyHash(key));
    _prefs?.setInt('lic_ok', DateTime.now().millisecondsSinceEpoch);
    myLicense = await _fb.getLicense(key);
    licensed = true;
    notifyListeners();
    return null;
  }

  Future<void> logout() async {
    await _prefs?.remove('lic_hash');
    licensed = false;
    myLicense = null;
    notifyListeners();
  }

  bool get agreed => _prefs?.getBool('agreed') ?? false;
  void agree() {
    _prefs?.setBool('agreed', true);
    notifyListeners();
  }

  String? takeToast() {
    final c = config;
    if (c == null || !c.toastOn || c.toastId.isEmpty) return null;
    if (_prefs?.getString('toast_seen') == c.toastId) return null;
    _prefs?.setString('toast_seen', c.toastId);
    final pick = lang == 'fr' ? c.toastFr : c.toastEn;
    final r = pick.isNotEmpty ? pick : (c.toastFr.isNotEmpty ? c.toastFr : c.toastEn);
    return r.isEmpty ? null : r;
  }

  /// Toast reçu en temps réel (via l'abonnement Firestore) et pas encore affiché à l'écran.
  String? consumePendingToast() {
    final t = _pendingToast;
    _pendingToast = null;
    return t;
  }

  @override
  void dispose() {
    _cfgSub?.cancel();
    super.dispose();
  }

  Future<void> addHistory(String p) async {
    if (p.isEmpty) return;
    history.removeWhere((h) => h.pwd == p);
    history.insert(0, HistItem(p, DateTime.now().millisecondsSinceEpoch));
    if (history.length > 50) history = history.sublist(0, 50);
    notifyListeners();
    await _saveHistory();
  }

  Future<void> clearHistory() async {
    history = [];
    notifyListeners();
    await _saveHistory();
  }

  Future<void> _saveHistory() => _secure.write(
      key: 'history',
      value: jsonEncode(history.map((h) => {'p': h.pwd, 't': h.ts}).toList()));

  Future<void> _persist() => _secure.write(
      key: 'vault', value: jsonEncode(entries.map((e) => e.toJson()).toList()));

  /// Copie + efface le presse-papiers après 30 s.
  Future<void> copy(BuildContext context, String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    Timer(const Duration(seconds: 30), () async {
      final cur = await Clipboard.getData(Clipboard.kTextPlain);
      if (cur?.text == text) Clipboard.setData(const ClipboardData(text: ''));
    });
    if (context.mounted) snack(context, l.t('copied'));
  }
}

void snack(BuildContext context, String msg) {
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(SnackBar(
    content: Text(msg),
    behavior: SnackBarBehavior.floating,
    duration: const Duration(seconds: 2),
  ));
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  static AppState of(BuildContext c) =>
      c.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
