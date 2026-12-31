import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'accueil.dart';
import 'authentification.dart';
import 'composants.dart';
import 'db.dart';
import 'profil.dart';
import 'style.dart';

/// Porte d'entrée : la page de connexion, ou l'accueil une fois connecté.
class Porte extends StatefulWidget {
  final Authentification? auth; // null = Firebase pas encore configuré
  final Widget Function(String? nom, Future<void> Function() onCompte) accueil;
  final Future<Donnees> Function() donnees; // chiffres du profil
  const Porte(
      {super.key,
      required this.auth,
      this.accueil = _accueil,
      this.donnees = Db.donnees});

  static Widget _accueil(String? nom, Future<void> Function() onCompte) =>
      Accueil(nom: nom, onCompte: onCompte);

  @override
  State<Porte> createState() => _PorteState();
}

class _PorteState extends State<Porte> {
  late final _compte = widget.auth?.compte;
  bool _sansCompte = false; // choix oublié à la fermeture de l'app

  @override
  Widget build(BuildContext context) => StreamBuilder<Compte?>(
        stream: _compte,
        builder: (context, etat) {
          if (_compte != null &&
              etat.connectionState == ConnectionState.waiting) {
            return const Scaffold(backgroundColor: creme); // un court instant
          }
          final compte = etat.data;
          if (compte == null && !_sansCompte) {
            return PageConnexion(
                auth: widget.auth,
                onSansCompte: () => setState(() => _sansCompte = true));
          }
          return widget.accueil(compte?.pseudo, () => _profil(compte));
        },
      );

  Future<void> _profil(Compte? compte) => Navigator.push(
      context,
      MaterialPageRoute<void>(
          builder: (_) => PageProfil(
                compte: compte,
                charger: widget.donnees,
                onRenommer: (nom) => widget.auth!.renommer(nom),
                onQuitter: () {
                  setState(() => _sansCompte = false);
                  if (compte != null) widget.auth!.deconnecter();
                },
              )));
}

/// Connexion et inscription : e-mail, Google ou Apple.
class PageConnexion extends StatefulWidget {
  final Authentification? auth;
  final VoidCallback onSansCompte;
  const PageConnexion(
      {super.key, required this.auth, required this.onSansCompte});

  @override
  State<PageConnexion> createState() => _PageConnexionState();
}

class _PageConnexionState extends State<PageConnexion> {
  final _formulaire = GlobalKey<FormState>();
  final _nom = TextEditingController();
  final _email = TextEditingController();
  final _motDePasse = TextEditingController();
  bool _inscription = false;
  bool _visible = false; // mot de passe en clair
  bool _occupe = false; // une demande est en cours
  String? _message;

  @override
  void dispose() {
    _nom.dispose();
    _email.dispose();
    _motDePasse.dispose();
    super.dispose();
  }

  /// Lance une action de connexion ; en cas de succès, c'est Porte qui change d'écran.
  Future<void> _lancer(Future<void> Function(Authentification) action,
      {String? succes}) async {
    if (_occupe) return;
    final auth = widget.auth;
    if (auth == null) {
      setState(() => _message = 'La connexion n’est pas encore configurée. '
          'Voir docs/connexion.md.');
      return;
    }
    setState(() {
      _occupe = true;
      _message = null;
    });
    String? message = succes;
    try {
      await action(auth);
    } on ConnexionAnnulee {
      message = null;
    } on ErreurConnexion catch (e) {
      message = e.message;
    } finally {
      if (mounted) {
        setState(() {
          _occupe = false;
          _message = message;
        });
      }
    }
  }

  void _valider() {
    if (!_formulaire.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final nom = _nom.text.trim();
    final email = _email.text.trim(), motDePasse = _motDePasse.text;
    _lancer((a) async {
      await (_inscription
          ? a.inscrire(nom, email, motDePasse)
          : a.connecter(email, motDePasse));
      TextInput
          .finishAutofillContext(); // propose d'enregistrer le mot de passe
    });
  }

  void _oublie() {
    final email = _email.text.trim();
    if (_erreurEmail(email) != null) {
      setState(() => _message = 'Écris d’abord ton e-mail ci-dessus.');
      return;
    }
    _lancer((a) => a.motDePasseOublie(email),
        succes: 'Si un compte existe avec cet e-mail, '
            'un lien vient de t’être envoyé.');
  }

  void _basculer(bool inscription) => setState(() {
        _inscription = inscription;
        _message = null;
      });

  static String? _erreurEmail(String? v) =>
      RegExp(r'^\S+@\S+\.\S+$').hasMatch((v ?? '').trim())
          ? null
          : 'Entre un e-mail valide.';

  String? _erreurMotDePasse(String? v) => switch (v ?? '') {
        '' => 'Entre ton mot de passe.',
        final m when _inscription && m.length < 8 => '8 caractères minimum.',
        _ => null,
      };

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: creme,
          body: SafeArea(
            child: Form(
              key: _formulaire,
              child: AutofillGroup(
                child: ListView(padding: const EdgeInsets.all(24), children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child:
                        Text('Assortis', style: syne(55).copyWith(height: 1)),
                  ),
                  const SizedBox(height: 4),
                  Text(
                      _inscription
                          ? '— crée ton dressing.'
                          : '— ton dressing t’attend.',
                      style: serif(21)),
                  const SizedBox(height: 24),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: [
                      Pastille('CONNEXION',
                          active: !_inscription, onTap: () => _basculer(false)),
                      const SizedBox(width: 8),
                      Pastille('INSCRIPTION',
                          active: _inscription, onTap: () => _basculer(true)),
                    ]),
                  ),
                  const SizedBox(height: 20),
                  if (_inscription) ...[
                    TextFormField(
                      key: const ValueKey('nom'),
                      controller: _nom,
                      validator: erreurNom,
                      textInputAction: TextInputAction.next,
                      autocorrect: false,
                      autofillHints: const [AutofillHints.newUsername],
                      style: sans(15, 500),
                      decoration: champ('Nom d’utilisateur'),
                    ),
                    const SizedBox(height: 14),
                  ],
                  TextFormField(
                    key: const ValueKey('email'),
                    controller: _email,
                    validator: _erreurEmail,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    autocorrect: false,
                    autofillHints: const [AutofillHints.email],
                    style: sans(15, 500),
                    decoration: champ('E-mail'),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    key: const ValueKey('motDePasse'),
                    controller: _motDePasse,
                    validator: _erreurMotDePasse,
                    obscureText: !_visible,
                    textInputAction: TextInputAction.done,
                    onFieldSubmitted: (_) => _valider(),
                    autofillHints: [
                      _inscription
                          ? AutofillHints.newPassword
                          : AutofillHints.password
                    ],
                    style: sans(15, 500),
                    decoration: champ('Mot de passe').copyWith(
                      suffixIcon: IconButton(
                        tooltip: _visible
                            ? 'Masquer le mot de passe'
                            : 'Afficher le mot de passe',
                        color: encre,
                        icon: Icon(
                            _visible ? Icons.visibility_off : Icons.visibility),
                        onPressed: () => setState(() => _visible = !_visible),
                      ),
                    ),
                  ),
                  if (_inscription)
                    const SizedBox(height: 20)
                  else
                    Align(
                      alignment: Alignment.centerRight,
                      child: _lien('Mot de passe oublié ?', _oublie),
                    ),
                  if (_message case final message?)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: Semantics(
                          liveRegion: true,
                          child: Text(message, style: sans(14, 700))),
                    ),
                  BoutonLarge(
                    texte: _occupe
                        ? 'UN INSTANT…'
                        : _inscription
                            ? 'CRÉER MON COMPTE'
                            : 'SE CONNECTER',
                    fond: citron,
                    onTap: _occupe ? null : _valider,
                  ),
                  const SizedBox(height: 18),
                  Text('ou', textAlign: TextAlign.center, style: serif(20)),
                  const SizedBox(height: 18),
                  BoutonLarge(
                    texte: 'Continuer avec Google',
                    icone: Image.asset('assets/images/google.png',
                        width: 20, height: 20, excludeFromSemantics: true),
                    fond: Colors.white,
                    onTap:
                        _occupe ? null : () => _lancer((a) => a.avecGoogle()),
                  ),
                  const SizedBox(height: 14),
                  BoutonLarge(
                    texte: 'Continuer avec Apple',
                    icone: const Icon(Icons.apple, color: Colors.white),
                    fond: Colors.black,
                    encreTexte: Colors.white,
                    onTap: _occupe ? null : () => _lancer((a) => a.avecApple()),
                  ),
                  const SizedBox(height: 14),
                  Center(
                      child: _lien('Continuer sans compte',
                          _occupe ? null : widget.onSansCompte)),
                ]),
              ),
            ),
          ),
        ),
      );

  Widget _lien(String texte, VoidCallback? action) => TextButton(
        style: TextButton.styleFrom(foregroundColor: encre),
        onPressed: action,
        child: Text(texte,
            style:
                sans(13, 700).copyWith(decoration: TextDecoration.underline)),
      );
}
