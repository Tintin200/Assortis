# Connexion et inscription : comprendre et refaire l'intégration

Sommaire : [1. L'idée](#1-lidée) · [2. Le code](#2-le-code) · [3. Configurer Firebase](#3-configurer-firebase-e-mail) · [4. Google](#4-activer-google) · [5. Apple](#5-activer-apple) · [6. Vérifier](#6-vérifier) · [7. Pannes](#7-pannes-fréquentes) · [8. Avant de publier](#8-avant-de-publier) · [9. Refaire dans une autre app](#9-refaire-dans-une-autre-app)

## 1. L'idée

Trois acteurs interviennent :

| Acteur | Son rôle |
|---|---|
| **L'app** | Affiche les boutons et réagit au résultat. |
| **Google / Apple** | Prouve l'identité de la personne. L'app ne voit jamais son mot de passe Google ou Apple. |
| **Firebase Auth** | Tient la liste des comptes d'Assortis, vérifie les preuves et garde la session ouverte. |

La preuve s'appelle un **jeton d'identité** (*ID token*). C'est un petit texte signé par Google ou Apple qui dit : « cette personne est bien lina@gmail.com, et ce jeton est destiné à l'app Assortis ». On peut le lire, mais pas le fabriquer sans la clé secrète de Google.

```
 App                     Google                  Firebase
  │  1. authenticate()     │                        │
  ├───────────────────────>│                        │
  │     (choix du compte)  │                        │
  │  2. jeton signé        │                        │
  │<───────────────────────┤                        │
  │  3. signInWithCredential(jeton)                 │
  ├────────────────────────────────────────────────>│
  │                        │   vérifie la signature,│
  │                        │   crée ou retrouve     │
  │  4. compte connecté    │   le compte            │
  │<────────────────────────────────────────────────┤
```

Trois conséquences :

- **Connexion et inscription sont la même action** avec Google et Apple : Firebase crée le compte à la première visite. La distinction n'existe que pour l'e-mail.
- **Google doit reconnaître ton app**, sinon n'importe qui pourrait se faire passer pour elle. Il compare le nom du paquet (`org.assortis.assortis`) et l'empreinte de la clé qui a signé l'app (le **SHA-1**). C'est la cause de panne la plus courante.
- **La session est conservée.** Au redémarrage, Firebase redonne le compte sans rien demander.

Avec Apple sur Android, il n'existe pas de fenêtre native. Firebase ouvre donc la page web d'Apple, reçoit la réponse sur son propre serveur, puis revient dans l'app. C'est pour cela qu'il faut déclarer une adresse de retour chez Apple.

## 2. Le code

| Fichier | Rôle |
|---|---|
| `lib/firebase_options.dart` | Identifiants du projet Firebase. Provisoire, remplacé à l'étape 3. |
| `lib/authentification.dart` | Seul fichier qui parle à Firebase, Google et Apple. |
| `lib/connexion.dart` | `Porte` (quel écran montrer) et `PageConnexion` (le formulaire). |
| `lib/profil.dart` | `PageProfil` : nom d'utilisateur, chiffres, déconnexion. |
| `lib/main.dart` | Démarre Firebase avant d'afficher l'app. |

### L'idée centrale : l'écran suit le compte

Aucun bouton n'ouvre l'accueil lui-même. Firebase fournit un **flux** (`Stream`), un tuyau qui émet une valeur à chaque changement : `null` si personne n'est connecté, le compte sinon.

```dart
Stream<Compte?> get compte => _firebase.userChanges().map(...);
```

Firebase propose deux flux : `authStateChanges()` signale seulement les connexions et déconnexions ; `userChanges()` signale aussi les changements de nom. Il nous faut le second : à l'inscription, Firebase crée le compte **puis** enregistre le nom, et « SALUT ✦ » doit se mettre à jour.

`Porte` écoute ce flux avec un `StreamBuilder` et choisit l'écran :

```
flux = null    ->  PageConnexion
flux = compte  ->  Accueil
```

Connexion, déconnexion et redémarrage passent donc tous par le même chemin. Rien à synchroniser à la main.

### Google : deux étapes

```dart
final choisi = await google.authenticate();            // 1. preuve de Google
await _firebase.signInWithCredential(                  // 2. échange chez Firebase
    GoogleAuthProvider.credential(idToken: choisi.authentication.idToken));
```

`GoogleSignIn.instance.initialize()` doit être appelé **une seule fois**, et terminé avant le reste. D'où le `late final` : le code ne s'exécute qu'au premier usage, puis son résultat est réutilisé.

> Beaucoup de tutoriels utilisent encore `GoogleSignIn().signIn()`. C'est l'ancienne version (6 et avant) ; elle ne compile plus avec la version 7.

### Apple : une étape

```dart
await _firebase.signInWithProvider(AppleAuthProvider());
```

Firebase fait lui-même les deux étapes. Le paquet `sign_in_with_apple`, souvent cité, n'est pas nécessaire ici.

### Les erreurs

`_traduire` transforme les erreurs techniques en deux cas simples pour l'écran :

- `ConnexionAnnulee` : la personne a fermé la fenêtre, on n'affiche rien.
- `ErreurConnexion` : un message en français à afficher.

« E-mail inconnu » et « mauvais mot de passe » donnent exprès le même message. Sinon, on pourrait tester des adresses pour savoir qui a un compte.

### Les tests

`Authentification` est une classe abstraite : une liste de ce qu'on sait faire, sans dire comment. L'app utilise `AuthFirebase`, les tests utilisent `FausseAuth`. On teste ainsi l'écran sans internet ni vrai compte.

## 3. Configurer Firebase (e-mail)

À faire une fois, avec un compte Google. Gratuit pour ces méthodes à l'échelle d'un petit projet.

**a. Créer le projet.** Sur <https://console.firebase.google.com>, crée un projet « Assortis ». Google Analytics n'est pas nécessaire.

**b. Activer l'e-mail.** *Authentication → Commencer → Sign-in method → E-mail/Mot de passe → Activer*.

**c. Installer les outils** (dans le terminal, une fois par ordinateur) :

```sh
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
export PATH="$PATH:$HOME/.pub-cache/bin"
```

La dernière ligne permet au terminal de trouver `flutterfire`. Pour la rendre permanente, ajoute-la à `~/.zshrc`.

**d. Relier l'app**, depuis le dossier du projet :

```sh
flutterfire configure
```

Choisis ton projet, puis **Android** seulement. La commande :

- remplace `lib/firebase_options.dart` par le vrai ;
- crée `android/app/google-services.json` ;
- ajoute le plugin `com.google.gms.google-services` dans les fichiers Gradle.

Relance ensuite l'app **complètement** (arrêt puis `flutter run`) : un simple rechargement ne suffit pas quand la partie Android change. L'inscription par e-mail doit fonctionner.

> Ces deux fichiers contiennent des identifiants, pas des mots de passe : ils se retrouvent de toute façon dans l'app publiée. Ce qui protège les comptes, ce sont Firebase et l'empreinte de l'app.

## 4. Activer Google

**a. Trouver ton SHA-1.** Pour la clé de développement :

```sh
keytool -list -v -keystore ~/.android/debug.keystore -alias androiddebugkey -storepass android
```

Copie la ligne `SHA1`. Chaque ordinateur a sa propre clé de développement, donc son propre SHA-1. Si `keytool` réclame Java, utilise celui d'Android Studio : `"/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin/keytool"`.

**b. Le déclarer.** Console Firebase → *Paramètres du projet → Général → Vos applications → Android → Ajouter une empreinte*.

> « Votre projet ne comporte aucune application » ? L'app n'est pas encore déclarée. Clique sur l'icône Android : le formulaire demande le nom du paquet (`org.assortis.assortis`) et le SHA-1. Ignore ensuite les étapes proposées (fichier à télécharger, SDK) : `flutterfire configure` s'en charge.

**c. Activer.** *Authentication → Sign-in method → Google → Activer*, puis choisis un e-mail d'assistance.

**d. Relancer `flutterfire configure`.** Étape souvent oubliée : l'activation crée un nouvel identifiant, et `google-services.json` doit être mis à jour pour le contenir. Pour vérifier, le fichier doit contenir `"client_type": 3`.

**e.** Relance l'app complètement. L'émulateur doit avoir le Play Store et un compte Google ajouté dans ses réglages.

## 5. Activer Apple

Il faut un compte **Apple Developer payant** (99 $ par an). Sans lui, laisse cette étape pour plus tard : le reste fonctionne.

Sur <https://developer.apple.com/account> → *Certificates, Identifiers & Profiles* :

**a. App ID** (l'app). *Identifiers → + → App IDs → App*. Bundle ID : `org.assortis.assortis`. Coche **Sign in with Apple**. Il est obligatoire même sans version iPhone, car l'étape suivante s'y rattache.

**b. Services ID** (la version web, utilisée par Android). *Identifiers → + → Services IDs*, par exemple `org.assortis.assortis.web`. Ouvre-le, coche **Sign in with Apple → Configure**, choisis l'App ID précédent, puis remplis :

- domaine : `TON-PROJET.firebaseapp.com`
- adresse de retour : `https://TON-PROJET.firebaseapp.com/__/auth/handler`

`TON-PROJET` est l'ID du projet, visible dans les paramètres Firebase. Valide avec *Done*, *Continue*, puis *Save*.

**c. Clé privée.** *Keys → +*, coche **Sign in with Apple → Configure**, choisis l'App ID, confirme, télécharge le fichier `.p8`. **Il ne se télécharge qu'une fois.** Note aussi le *Key ID*.

> Contrairement aux fichiers Firebase, cette clé est un vrai secret. Garde-la hors du projet. Par sécurité, `.gitignore` exclut les `.p8`.

**d. Firebase.** *Authentication → Sign-in method → Apple → Activer*, puis remplis : Services ID, *Team ID* (dans *Membership details* chez Apple), Key ID et contenu du `.p8`. Le SHA-1 de l'étape 4 est aussi nécessaire.

Rien à changer dans le code.

À savoir : Apple ne donne le nom **qu'à la toute première connexion**, et la personne peut masquer son e-mail (adresse en `@privaterelay.appleid.com`). L'app doit donc accepter un compte sans nom.

## 6. Vérifier

1. Crée un compte par e-mail : il apparaît dans *Authentication → Users*.
2. Ferme et rouvre l'app : tu arrives directement sur l'accueil.
3. Touche « SALUT » en haut de l'accueil, change ton nom, puis déconnecte-toi.
4. Essaie un mauvais mot de passe, puis le mode avion : un message clair s'affiche.
5. Ouvre Google puis referme la fenêtre : rien ne doit s'afficher.

## 7. Pannes fréquentes

Le vrai message est dans la console de `flutter run`, sur une ligne qui commence par `Google :` ou `Firebase :`.

| Symptôme | Cause probable |
|---|---|
| « La connexion n'est pas encore configurée » | Étape 3d pas faite, ou app pas relancée complètement. |
| Google : on choisit un compte, puis rien | SHA-1 absent ou faux. Google renvoie alors `canceled`, comme une vraie annulation. |
| `serverClientId must be provided` | `flutterfire configure` pas relancé après l'activation de Google (4d). |
| `operation-not-allowed` | Méthode non activée dans la console Firebase. |
| Google marche chez toi, pas depuis le Play Store | SHA-1 de publication manquant (partie 8). |
| Apple : `invalid_client` ou page d'erreur | Services ID ou adresse de retour différents entre Apple et Firebase. |

## 8. Avant de publier

- **SHA-1 du Play Store.** Google re-signe l'app avec sa propre clé. Copie son SHA-1 depuis la Play Console (page sur la signature de l'app) et ajoute-le dans Firebase, en plus de celui de développement.
- **Suppression du compte.** Google Play et l'App Store l'exigent dans l'app quand on peut y créer un compte. **Pas encore codé** (`FirebaseAuth.instance.currentUser!.delete()` est le point de départ).
- **Vérification de l'e-mail.** Aujourd'hui, on peut s'inscrire avec l'adresse de quelqu'un d'autre. À ajouter avec `sendEmailVerification()` si le compte sert un jour à partager ou à stocker des données.
- **Vêtements non liés au compte.** Ils restent sur le téléphone : deux comptes sur le même appareil voient le même dressing, et changer de téléphone ne les transfère pas. Il faudrait pour cela une base en ligne, comme Firestore pour les données et Firebase Storage pour les photos.
- **iPhone.** Le projet n'a pas de dossier `ios`. Il faudra le créer (`flutter create --platforms=ios .`), relancer `flutterfire configure` avec iOS, puis suivre le README de `google_sign_in_ios` et activer *Sign in with Apple* dans Xcode.

## 9. Refaire dans une autre app

1. `flutter pub add firebase_core firebase_auth google_sign_in`
2. Console Firebase : projet, puis méthodes de connexion activées.
3. Paramètres du projet → *Vos applications* → icône Android : nom du paquet et SHA-1, puis *Enregistrer l'application*.
4. `flutterfire configure` (**après** les étapes 2 et 3).
5. Dans `main` : `WidgetsFlutterBinding.ensureInitialized()`, puis `await Firebase.initializeApp(...)`, puis `runApp`.
6. Un `StreamBuilder` sur `authStateChanges()` qui choisit l'écran.
7. Pour chaque bouton : obtenir la preuve, la donner à Firebase, traduire les erreurs.

Documentation officielle : [connexion Google et Apple avec Flutter](https://firebase.google.com/docs/auth/flutter/federated-auth) · [Apple sur Android](https://firebase.google.com/docs/auth/android/apple) · [google_sign_in](https://pub.dev/packages/google_sign_in)
