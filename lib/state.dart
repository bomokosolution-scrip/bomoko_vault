import 'dart:async';
import 'dart:convert';
import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n.dart';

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
