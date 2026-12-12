# Bomoko Vault

Gestionnaire de mots de passe + générateur sécurisé — développé par **Bomoko Solution** (WhatsApp +243 891 989 036).

- Générateur (`Random.secure`), indicateur de force animé
- Coffre chiffré (Android Keystore via `flutter_secure_storage`), recherche, ajout / édition / suppression
- Thème clair / sombre, Français / English
- Particules animées, filigrane « Bomoko Solution » animé, drawer, menu du bas, bouton flottant WhatsApp
- Presse-papiers effacé automatiquement après 30 s

## Build via GitHub Actions
1. Créez un dépôt GitHub et poussez ce dossier (branche `main`).
2. Onglet **Actions** → workflow *Build Android APK* (se lance au push, ou manuellement).
3. Téléchargez l'APK dans les **Artifacts** (`BomokoVault-release-apk`).

Le dossier `android/` est généré automatiquement par le workflow (`flutter create`), il n'est donc pas versionné.

## Build local
```bash
flutter create --platforms=android --org com.bomokosolution --project-name bomoko_vault .
cp -r android_res/. android/app/src/main/res/ && flutter pub get
flutter run
```
(Android : `minSdk` ≥ 23 requis par `flutter_secure_storage`.)
