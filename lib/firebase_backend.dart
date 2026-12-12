import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'remote.dart'; // RemoteConfig, License, keyHash

/// Toute la partie "en ligne" repose sur Firestore :
/// - config/current  : version, mise à jour forcée, maintenance, toast (temps réel)
/// - licenses/{hash}  : une licence par document, 1 appareil lié automatiquement
/// - admins/{uid}     : qui a le droit d'écrire (bootstrap manuel une seule fois)
class FirebaseBackend {
  final _db = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  User? get adminUser => _auth.currentUser;
  bool get isAdminSignedIn => _auth.currentUser != null;

  Stream<RemoteConfig> watchConfig() => _db
      .collection('config')
      .doc('current')
      .snapshots()
      .map((d) => RemoteConfig.fromJson(d.data() ?? {}));

  Future<RemoteConfig> fetchConfig() async {
    final d = await _db.collection('config').doc('current').get();
    return RemoteConfig.fromJson(d.data() ?? {});
  }

  Future<void> saveConfig(RemoteConfig c) =>
      _db.collection('config').doc('current').set(c.toJson());

  /// Vérifie la clé et l'attache automatiquement à cet appareil si c'est la 1ère fois.
  /// Retourne null si OK, sinon un code d'erreur traduit dans l10n.
  Future<String?> loginWithKey(String key, String deviceId) async {
    final ref = _db.collection('licenses').doc(keyHash(key));
    final snap = await ref.get();
    if (!snap.exists) return 'e_invalid';
    final lic = License.fromJson({...snap.data()!, 'k': ref.id});
    if (!lic.active) return 'e_disabled';
    if (lic.expired) return 'e_expired';
    if (lic.d.isEmpty) {
      try {
        await ref.update({'deviceId': deviceId, 'lastSeen': DateTime.now().toIso8601String()});
      } catch (_) {
        return 'e_offline';
      }
      return null;
    }
    if (lic.d.toUpperCase() != deviceId.toUpperCase()) return 'e_device';
    await ref.update({'lastSeen': DateTime.now().toIso8601String()});
    return null;
  }

  Future<License?> getLicense(String keyOrHash, {bool isHash = false}) async {
    final h = isHash ? keyOrHash : keyHash(keyOrHash);
    final d = await _db.collection('licenses').doc(h).get();
    if (!d.exists) return null;
    return License.fromJson({...d.data()!, 'k': h});
  }

  // ---------- Administration (nécessite un compte admin connecté) ----------

  Future<String?> adminSignIn(String email, String pass) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: pass);
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? e.code;
    }
  }

  Future<String?> adminSignUp(String email, String pass) async {
    try {
      await _auth.createUserWithEmailAndPassword(email: email, password: pass);
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message ?? e.code;
    }
  }

  Future<void> adminSignOut() => _auth.signOut();

  Stream<List<License>> watchLicenses() => _db
      .collection('licenses')
      .orderBy(FieldPath.documentId)
      .snapshots()
      .map((q) => q.docs.map((d) => License.fromJson({...d.data(), 'k': d.id})).toList());

  Future<void> createLicense(String keyHashId, License l) =>
      _db.collection('licenses').doc(keyHashId).set(l.toJson());

  Future<void> updateLicense(String keyHashId, Map<String, dynamic> fields) =>
      _db.collection('licenses').doc(keyHashId).update(fields);

  Future<void> deleteLicense(String keyHashId) =>
      _db.collection('licenses').doc(keyHashId).delete();

  /// Envoie un toast instantané à toutes les applications ouvertes (temps réel Firestore).
  Future<void> pushToast({required String fr, required String en}) =>
      _db.collection('config').doc('current').set({
        'toast': {
          'enabled': true,
          'id': DateTime.now().millisecondsSinceEpoch.toString(),
          'fr': fr,
          'en': en,
        }
      }, SetOptions(merge: true));
}
