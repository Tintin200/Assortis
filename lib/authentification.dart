// Tout ce qui parle à Firebase, Google et Apple est ici ; les écrans n'en
// connaissent que la classe Authentification. Explications : docs/connexion.md.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'firebase_options.dart';

/// La personne connectée.
class Compte {
  final String? nom, email; // Apple peut ne donner ni l'un ni l'autre
  const Compte({this.nom, this.email});

  /// Le nom affiché : « Lina Martin » (Google) donne « Lina ».
  String? get pseudo {
    final premier = (nom ?? '').trim().split(' ').first;
    return premier.isEmpty ? null : premier;
  }
}

/// Message d'erreur si le nom d'utilisateur ne convient pas, sinon null.
String? erreurNom(String? v) =>
    RegExp(r'^[\p{L}\p{N}._-]{2,20}$', unicode: true).hasMatch((v ?? '').trim())
        ? null
        : '2 à 20 lettres ou chiffres, sans espace.';

/// Échec à montrer tel quel à l'utilisateur.
class ErreurConnexion implements Exception {
  final String message;
  const ErreurConnexion(this.message);
}

/// L'utilisateur a refermé la fenêtre Google ou Apple : rien à afficher.
class ConnexionAnnulee implements Exception {}

abstract class Authentification {
  /// Émet le compte connecté au démarrage, puis à chaque changement ; null = personne.
  Stream<Compte?> get compte;

  Future<void> connecter(String email, String motDePasse);
  Future<void> inscrire(String nom, String email, String motDePasse);
  Future<void> renommer(String nom);
  Future<void> motDePasseOublie(String email);
  Future<void> avecGoogle();
  Future<void> avecApple();
  Future<void> deconnecter();
}

/// Démarre Firebase, ou renvoie null tant que `flutterfire configure` n'a pas été lancé.
Future<Authentification?> demarrerAuthentification() async {
  final FirebaseOptions options;
  try {
    options = DefaultFirebaseOptions.currentPlatform;
  } on UnsupportedError catch (e) {
    debugPrint('Connexion désactivée : ${e.message}');
    return null;
  }
  await Firebase.initializeApp(options: options);
  return AuthFirebase();
}

class AuthFirebase implements Authentification {
  final _firebase = FirebaseAuth.instance;

  // initialize() ne doit être appelé qu'une fois, et terminé avant tout le reste.
  late final Future<GoogleSignIn> _google = () async {
    // Sans paramètre : l'identifiant vient de android/app/google-services.json.
    await GoogleSignIn.instance.initialize();
    return GoogleSignIn.instance;
  }();

  @override
  // userChanges et non authStateChanges, qui ne signale pas les changements de nom.
  Stream<Compte?> get compte => _firebase.userChanges().map(
      (u) => u == null ? null : Compte(nom: u.displayName, email: u.email));

  @override
  Future<void> connecter(String email, String motDePasse) => _traduire(() =>
      _firebase.signInWithEmailAndPassword(email: email, password: motDePasse));

  @override
  Future<void> inscrire(String nom, String email, String motDePasse) =>
      _traduire(() async {
        final cree = await _firebase.createUserWithEmailAndPassword(
            email: email, password: motDePasse);
        try {
          await cree.user!.updateDisplayName(nom);
        } on FirebaseAuthException catch (e) {
          // Le compte existe déjà : le nom se corrigera depuis le profil.
          debugPrint('Nom non enregistré : ${e.code}');
        }
      });

  @override
  Future<void> renommer(String nom) =>
      _traduire(() => _firebase.currentUser!.updateDisplayName(nom));

  @override
  Future<void> motDePasseOublie(String email) => _traduire(() async {
        await _firebase.setLanguageCode('fr'); // langue de l'e-mail envoyé
        await _firebase.sendPasswordResetEmail(email: email);
      });

  @override
  Future<void> avecGoogle() => _traduire(() async {
        // 1. Google fait choisir un compte et renvoie un jeton signé.
        final google = await _google;
        final choisi = await google.authenticate();
        // 2. Firebase vérifie ce jeton, puis crée ou retrouve le compte.
        await _firebase.signInWithCredential(GoogleAuthProvider.credential(
            idToken: choisi.authentication.idToken));
      });

  @override
  Future<void> avecApple() => _traduire(() async {
        // Firebase ouvre la page d'Apple et récupère le jeton lui-même.
        final apple = AppleAuthProvider()
          ..addScope('email')
          ..addScope('name');
        await _firebase.signInWithProvider(apple);
      });

  @override
  Future<void> deconnecter() async {
    await _firebase.signOut();
    try {
      // Sinon Google reprendrait le même compte sans demander.
      await (await _google).signOut();
    } on GoogleSignInException catch (e) {
      debugPrint('Déconnexion Google : $e'); // déjà déconnecté de Firebase
    }
  }

  /// Exécute une action et transforme les erreurs techniques en messages clairs.
  Future<void> _traduire(Future<void> Function() action) async {
    try {
      await action();
    } on GoogleSignInException catch (e) {
      // À lire en cas de souci : une mauvaise configuration (SHA-1...) peut
      // aussi arriver ici sous le code « canceled ».
      debugPrint('Google : $e');
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw ConnexionAnnulee();
      }
      throw const ErreurConnexion(
          'La connexion Google a échoué. Réessaie dans un instant.');
    } on FirebaseAuthException catch (e) {
      debugPrint('Firebase : ${e.code} ${e.message}');
      if (const {'web-context-canceled', 'canceled'}.contains(e.code)) {
        throw ConnexionAnnulee();
      }
      throw ErreurConnexion(messageErreur(e.code));
    }
  }
}

@visibleForTesting
String messageErreur(String code) => switch (code) {
      // Volontairement le même message : ne pas révéler quels e-mails ont un compte.
      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' =>
        'E-mail ou mot de passe incorrect.',
      'email-already-in-use' =>
        'Un compte existe déjà avec cet e-mail. Connecte-toi plutôt.',
      'account-exists-with-different-credential' =>
        'Cet e-mail est déjà lié à une autre méthode de connexion.',
      'invalid-email' => 'Cet e-mail n’est pas valide.',
      'weak-password' => 'Ce mot de passe est trop simple.',
      'network-request-failed' => 'Pas de connexion internet.',
      'too-many-requests' => 'Trop d’essais. Réessaie dans quelques minutes.',
      'user-disabled' => 'Ce compte a été désactivé.',
      'operation-not-allowed' =>
        'Cette méthode de connexion n’est pas activée.',
      _ => 'La connexion a échoué ($code).',
    };
