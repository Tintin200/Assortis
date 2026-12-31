import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'authentification.dart';
import 'composants.dart';
import 'db.dart';
import 'exemples.dart';
import 'models/piece.dart';
import 'style.dart';

/// Profil de la personne connectée, ou invitation à se connecter.
class PageProfil extends StatefulWidget {
  final Compte? compte; // null = sans compte
  final Future<Donnees> Function() charger;
  final Future<void> Function(String nom) onRenommer;
  final VoidCallback onQuitter; // se déconnecter, ou aller se connecter
  const PageProfil(
      {super.key,
      required this.compte,
      this.charger = Db.donnees,
      required this.onRenommer,
      required this.onQuitter});

  @override
  State<PageProfil> createState() => _PageProfilState();
}

class _PageProfilState extends State<PageProfil> {
  final _formulaire = GlobalKey<FormState>();
  late String? _nom = widget.compte?.pseudo;
  late final _champNom = TextEditingController(text: _nom);
  Donnees? _donnees;
  bool _occupe = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    final donnees = await widget.charger();
    if (mounted) setState(() => _donnees = donnees);
  }

  Future<void> _basculerExemples(bool presents) async {
    if (_occupe) return;
    setState(() => _occupe = true);
    try {
      await (presents ? retirerExemples() : ajouterExemples());
      await _charger();
    } finally {
      if (mounted) setState(() => _occupe = false);
    }
  }

  @override
  void dispose() {
    _champNom.dispose();
    super.dispose();
  }

  Future<void> _enregistrer() async {
    if (_occupe || !_formulaire.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final nom = _champNom.text.trim();
    setState(() {
      _occupe = true;
      _message = null;
    });
    String message;
    try {
      await widget.onRenommer(nom);
      message = 'C’est noté, $nom !';
      _nom = nom;
    } on ErreurConnexion catch (e) {
      message = e.message;
    }
    if (mounted) {
      setState(() {
        _occupe = false;
        _message = message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final compte = widget.compte;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: creme,
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(24), children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                decoration: relief(Colors.white, 30),
                child: IconButton(
                    tooltip: 'Retour',
                    color: encre,
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.pop(context)),
              ),
            ),
            const SizedBox(height: 18),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text('Profil', style: syne(55).copyWith(height: 1)),
            ),
            const SizedBox(height: 4),
            Text('— c’est toi, en bref.', style: serif(21)),
            const SizedBox(height: 24),
            _carte(compte),
            const SizedBox(height: 28),
            if (compte != null) ..._nomModifiable(),
            BoutonLarge(
              texte: compte == null ? 'SE CONNECTER' : 'SE DÉCONNECTER',
              fond: compte == null ? citron : Colors.white,
              onTap: () {
                Navigator.pop(context);
                widget.onQuitter();
              },
            ),
            // Absent de l'app publiée.
            if (kDebugMode && _donnees != null) ..._exemples(_donnees!.$1),
          ]),
        ),
      ),
    );
  }

  List<Widget> _exemples(List<Piece> pieces) {
    final presents = pieces.any(estExemple);
    return [
      const SizedBox(height: 28),
      Text('Développement', style: serif(20)),
      const SizedBox(height: 10),
      BoutonLarge(
        texte: presents
            ? 'RETIRER LES VÊTEMENTS D’EXEMPLE'
            : 'AJOUTER DES VÊTEMENTS D’EXEMPLE',
        fond: ciel,
        onTap: _occupe ? null : () => _basculerExemples(presents),
      ),
    ];
  }

  Widget _carte(Compte? compte) => Container(
        padding: const EdgeInsets.all(20),
        decoration: relief(violet, 28),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Avatar(nom: _nom, taille: 64),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_nom ?? (compte == null ? 'Invité' : 'Sans nom'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: serif(32, Colors.white)),
                    const SizedBox(height: 4),
                    Text(
                        compte == null
                            ? 'Tu utilises Assortis sans compte.'
                            : compte.email ?? 'E-mail non communiqué',
                        style: sans(13, 500, Colors.white)),
                  ]),
            ),
          ]),
          const SizedBox(height: 18),
          Wrap(spacing: 10, runSpacing: 10, children: [
            _chiffre(_donnees?.$1.length, 'PIÈCE', citron),
            _chiffre(_donnees?.$2.length, 'FAVORITE', rose),
          ]),
        ]),
      );

  Widget _chiffre(int? n, String mot, Color fond) =>
      Etiquette('${n ?? '…'} $mot${(n ?? 0) > 1 ? 'S' : ''}', fond);

  List<Widget> _nomModifiable() => [
        Form(
          key: _formulaire,
          child: TextFormField(
            controller: _champNom,
            validator: erreurNom,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _enregistrer(),
            autocorrect: false,
            style: sans(15, 500),
            decoration: champ('Nom d’utilisateur'),
          ),
        ),
        const SizedBox(height: 14),
        if (_message case final message?)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Semantics(
                liveRegion: true, child: Text(message, style: sans(14, 700))),
          ),
        BoutonLarge(
          texte: _occupe ? 'UN INSTANT…' : 'ENREGISTRER LE NOM',
          fond: citron,
          onTap: _occupe ? null : _enregistrer,
        ),
        const SizedBox(height: 14),
      ];
}
