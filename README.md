# CongoTalent

Réseau professionnel de l'emploi en République du Congo : application Flutter (web installable, Android, iOS),
reliée à l’API CongoTalent (le backend est un projet séparé).

## Essayer sur votre PC (Windows)

Il faut Flutter 3.47+. **Démarrez d'abord le backend** (voir son guide). Copiez `.env.example` en `.env`,
indiquez `API_URL=http://localhost:8000`, puis :

```bat
dart tool/build.dart run -d chrome --web-port=8080
```
Émulateur Android : `dart tool/setup.dart`, `API_URL=http://10.0.2.2:8000`, puis `dart tool/build.dart run`.
Sur un téléphone du même Wi-Fi, mettez l'adresse IP du PC (et autorisez le port 8000 dans le pare-feu).

## Version à distribuer

```bat
dart tool/build.dart web
dart tool/build.dart apk
```
La mise en ligne de `build/web` est décrite dans `deploy/README.md` du back-end. Une version « release »
refuse une adresse non HTTPS (`ALLOW_HTTP=true` dans `.env` pour un essai local seulement).

Avant le Play Store :
1. **Clé de signature** : suivez https://docs.flutter.dev/deployment/android#sign-the-app
   (l'APK produit sans cela est signé avec la clé de débogage et sera refusé).
2. **Conditions et politique de confidentialité** : les textes de l'application
   (`lib/features/settings/settings_screens.dart`) sont à faire valider et à publier sur le web.
3. Google Play demande aussi une page web expliquant comment supprimer son compte.

iOS : sur un Mac avec Xcode, choisir une équipe de signature dans `ios/Runner.xcworkspace`.

## Fonctionnement de la liaison

- `lib/data/api/api_client.dart` : HTTP, jetons (renouvellement automatique), envoi de fichiers.
- `lib/data/repositories/api_repositories.dart` : actions de l'application.
- Les données sont rechargées après chaque action, au retour dans l'application et toutes les
  deux minutes. Une connexion Internet est nécessaire ; rien n'est consultable hors ligne.
- Le jeton de connexion est conservé dans le Keystore / Keychain du téléphone ; dans le navigateur,
  dans son stockage local chiffré.
- Les publications et candidatures sont en ligne immédiatement. Le badge « Entreprise vérifiée »
  est indépendant de l'activation du compte.

## Réglages : le fichier `.env`
Copiez `.env.example` en `.env` et complétez `API_URL` (et `SUPPORT_EMAIL`). Puis :

```sh
dart tool/build.dart web            # version web (PWA), dans build/web
dart tool/build.dart apk            # APK Android (après dart tool/setup.dart)
dart tool/build.dart run -d chrome  # essai
```

Les valeurs de `.env` sont lisibles dans l'application publiée : aucun secret.
Pour la version web hébergée sur le même domaine que l'API, laissez `API_URL` vide.
Pour l'essai en local, indiquez par exemple `API_URL=http://localhost:8000` et ajoutez l'adresse
de l'essai à `CORS_ORIGINS` côté serveur (`--web-port=8080` fixe le port).

## Application web installable (PWA)
- Fichiers dans `web/` : `manifest.json`, `sw.js`, `pwa.js` (fenêtres d'installation et de notifications).
- Chrome et Edge (Android, Windows, Linux, macOS) : bouton « Télécharger l'application ».
- iPhone, iPad, Safari sur Mac, Firefox : mode d'emploi affiché à l'écran.
- « Plus tard » masque la fenêtre pendant 7 jours ; elle reste accessible dans Paramètres.
- Installation et notifications : HTTPS obligatoire (ou `localhost`).

## Notifications push
Standard Web Push, gratuit, sans Firebase. Elles fonctionnent dans la version web et la PWA
(sur iPhone : iOS 16.4 ou plus récent, application ajoutée à l'écran d'accueil).
L'APK compilé n'en reçoit pas. Côté serveur : `VAPID_PRIVATE_KEY`.

## Limites connues

- Le mot de passe oublié demande un serveur SMTP configuré ; l'adresse e-mail n'est pas confirmée à l'inscription.
- L'application charge au plus 500 publications, 3000 commentaires et 2000 candidatures récentes :
  au-delà, il faudra paginer les écrans.

## Vérifications

- `dart analyze` : aucune remarque.
- Couche de données essayée contre le backend et un MySQL réels (52 vérifications).
- **Non vérifié** : compilation APK/iOS, affichage sur téléphone, appareil photo, choix et
  ouverture de fichiers, stockage sécurisé.
