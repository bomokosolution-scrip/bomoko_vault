import 'package:firebase_core/firebase_core.dart';

/// Options Firebase écrites directement à partir de google-services.json
/// (projet "bomoko-vault"). On les passe explicitement à Firebase.initializeApp :
/// cela fonctionne SANS le plugin Gradle "google-services", qui est fragile à
/// mettre en place automatiquement dans un workflow CI qui régénère le dossier
/// android/ à chaque build.
class DefaultFirebaseOptions {
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCIOB13IDTrWJZVqui2nMoZkQlB0icgdmI',
    appId: '1:590246571114:android:2278a78e2b36e326c26e13',
    messagingSenderId: '590246571114',
    projectId: 'bomoko-vault',
    storageBucket: 'bomoko-vault.firebasestorage.app',
  );

  static FirebaseOptions get currentPlatform => android;
}
