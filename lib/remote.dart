import 'dart:convert';

import 'package:crypto/crypto.dart';

/// Modèles partagés par firebase_backend.dart (lecture/écriture Firestore)
/// et state.dart (état de l'application).

String sha(String s) => sha256.convert(utf8.encode(s)).toString();
String keyHash(String key) => sha('bomoko|${key.trim().toUpperCase()}');
int _i(dynamic v) => v is int ? v : int.tryParse('$v') ?? 0;

/// Une licence = un document Firestore `licenses/{keyHash}`.
/// La clé en clair n'est jamais stockée, seul son hash (l'ID du document) l'est.
class License {
  String k, d, name, exp;
  bool active;
  License(
      {required this.k,
      this.d = '',
      this.name = '',
      this.exp = '',
      this.active = true});

  factory License.fromJson(Map j) => License(
      k: '${j['k'] ?? ''}',
      d: '${j['d'] ?? ''}',
      name: '${j['name'] ?? ''}',
      exp: '${j['exp'] ?? ''}',
      active: j['active'] != false);

  Map<String, dynamic> toJson() =>
      {'d': d, 'name': name, 'exp': exp, 'active': active};

  bool get expired {
    final t = DateTime.tryParse(exp);
    return t != null && DateTime.now().isAfter(t.add(const Duration(days: 1)));
  }
}

/// Document Firestore unique `config/current`, lu par toutes les applications
/// et modifié en direct depuis le panneau admin.
class RemoteConfig {
  int versionCode = 0, minVersionCode = 0;
  String versionName = '', apkUrl = '', apkUrl7 = '', apkUrl8 = '';
  String message = '', maintenanceMsg = '';
  bool force = false, maintenance = false, licenseRequired = false;
  bool toastOn = false;
  String toastId = '', toastFr = '', toastEn = '';

  RemoteConfig();

  factory RemoteConfig.fromJson(Map j) {
    final c = RemoteConfig();
    c.versionCode = _i(j['version_code']);
    c.minVersionCode = _i(j['min_version_code']);
    c.versionName = '${j['version_name'] ?? ''}';
    c.apkUrl = '${j['apk_url'] ?? ''}';
    c.apkUrl7 = '${j['apk_url_android7'] ?? ''}';
    c.apkUrl8 = '${j['apk_url_android8plus'] ?? ''}';
    c.message = '${j['message'] ?? ''}';
    c.force = j['force'] == true;
    c.maintenance = j['maintenance'] == true;
    c.maintenanceMsg = '${j['maintenance_message'] ?? ''}';
    c.licenseRequired = j['license_required'] == true;
    final t = j['toast'];
    if (t is Map) {
      c.toastOn = t['enabled'] == true;
      c.toastId = '${t['id'] ?? ''}';
      c.toastFr = '${t['fr'] ?? ''}';
      c.toastEn = '${t['en'] ?? ''}';
    }
    return c;
  }

  Map<String, dynamic> toJson() => {
        'version_code': versionCode,
        'version_name': versionName,
        'force': force,
        'min_version_code': minVersionCode,
        'apk_url': apkUrl,
        'apk_url_android7': apkUrl7,
        'apk_url_android8plus': apkUrl8,
        'message': message,
        'maintenance': maintenance,
        'maintenance_message': maintenanceMsg,
        'license_required': licenseRequired,
        'toast': {'enabled': toastOn, 'id': toastId, 'fr': toastFr, 'en': toastEn},
      };
}
