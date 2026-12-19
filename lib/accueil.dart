import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'couleurs.dart';
import 'db.dart';
import 'ecran_tenues.dart';
import 'edition_piece.dart';
import 'fiche_piece.dart';
import 'garde_robe.dart';
import 'models/piece.dart';
import 'tenues.dart';

const _creme = Color(0xFFF3EEE4);
const _encre = Color(0xFF121014);
const _citron = Color(0xFFD4FF3F);
const _violet = Color(0xFF5B3BFF);
const _rose = Color(0xFFFF8FD0);

// Polices variables : le poids passe par l'axe "wght", fontWeight seul ne suffit pas.
TextStyle _police(String famille, double taille, int graisse, Color couleur) =>
    TextStyle(
        fontFamily: famille,
        fontSize: taille,
        color: couleur,
        height: 1.15,
        fontVariations: [FontVariation('wght', graisse.toDouble())]);
TextStyle _syne(double taille, [Color c = _encre]) =>
    _police('Syne', taille, 800, c);
TextStyle _sans(double taille, [int graisse = 700, Color c = _encre]) =>
    _police('DMSans', taille, graisse, c);
TextStyle _serif(double taille, [Color c = _encre]) => TextStyle(
    fontFamily: 'InstrumentSerif',
    fontStyle: FontStyle.italic,
    fontSize: taille,
    height: 1,
    color: c);

/// Bordure encre et ombre pleine décalée, la signature de la maquette.
BoxDecoration _relief(Color fond, double rayon) => BoxDecoration(
      color: fond,
      borderRadius: BorderRadius.circular(rayon),
      border: Border.all(color: _encre, width: 2),
      boxShadow: const [BoxShadow(color: _encre, offset: Offset(3, 4))],
    );

typedef Donnees = (List<Piece>, Set<String>);

Future<Donnees> _depuisLaBase() async =>
    (await Db.toutes(), await Db.favoris());

class Accueil extends StatefulWidget {
  final Future<Donnees> Function() charger;
  const Accueil({super.key, this.charger = _depuisLaBase});

  @override
  State<Accueil> createState() => _AccueilState();
}

class _AccueilState extends State<Accueil> {
  List<Piece> _pieces = [];
  Set<String> _favoris = {};
  List<List<Piece>> _tenues = [];
  int _i = 0;
  Saison _saison = saisonDe(DateTime.now());

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    final (pieces, favoris) = await widget.charger();
    if (!mounted) return;
    final jour = DateTime.now();
    setState(() {
      _pieces = pieces;
      _favoris = favoris;
      _saison = saisonDe(jour);
      // Graine du jour : la tenue du jour reste la même jusqu'à demain.
      _tenues = tenues(pieces, _saison,
          random: Random(jour.year * 10000 + jour.month * 100 + jour.day));
      _i = 0;
    });
  }

  Future<void> _aller(Widget ecran) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => ecran));
    _charger();
  }

  Future<void> _porter() async {
    await Db.ajouterFavori(cleTenue(_tenues[_i]));
    await _charger();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tenue ajoutée à tes favoris')));
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: _creme,
          body: SafeArea(
            child: Stack(children: [
              ListView(
                padding: const EdgeInsets.only(top: 20, bottom: 110),
                children: [
                  _entete(),
                  const SizedBox(height: 18),
                  _tenueDuJour(),
                  const SizedBox(height: 50),
                  _bandeau(),
                  const SizedBox(height: 4),
                  _dernieres(),
                ],
              ),
              Positioned(left: 20, right: 20, bottom: 12, child: _navigation()),
            ]),
          ),
        ),
      );

  Widget _entete() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Stack(clipBehavior: Clip.none, children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('SALUT ✦',
                  style: _sans(12, 700, _encre.withOpacity(0.55))
                      .copyWith(letterSpacing: 0.5)),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text('On porte\nquoi ?',
                    style: _syne(54).copyWith(height: 0.9)),
              ),
            ]),
            Positioned(
              right: -8,
              top: 2,
              child: Transform.rotate(
                angle: -0.16,
                child:
                    _etiquette(_saison.name.toUpperCase(), _citron, taille: 13),
              ),
            ),
          ]),
          const SizedBox(height: 10),
          Text('— demande à ton dressing.', style: _serif(21)),
        ]),
      );

  Widget _etiquette(String texte, Color fond, {double taille = 12}) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: _relief(fond, 30),
        child: Text(texte, style: _sans(taille, 800)),
      );

  // shortcut: carte dessinée à la taille de la maquette puis mise à l'échelle ;
  // le texte n'y suit pas la taille de police du système. À refaire en flexible si besoin.
  Widget _tenueDuJour() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: FittedBox(
          fit: BoxFit.fitWidth,
          child: MediaQuery.withNoTextScaling(
            child: Container(
              width: 364,
              height: 330,
              decoration: _relief(_violet, 28),
              child: _tenues.isEmpty ? _sansTenue() : _avecTenue(_tenues[_i]),
            ),
          ),
        ),
      );

  Widget _sansTenue() => Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('TENUE DU JOUR', style: _sans(12, 800, _citron)),
              const SizedBox(height: 8),
              Text('Pas encore\nde tenue', style: _serif(36, Colors.white)),
              const SizedBox(height: 12),
              Text(
                  'Ajoute un haut et un bas, ou une robe, '
                  'de saison et aux couleurs accordées.',
                  style: _sans(14, 500, Colors.white)),
              const SizedBox(height: 24),
              _bouton('AJOUTER UNE PIÈCE', () => _aller(const EditionPiece())),
            ]),
      );

  Widget _avecTenue(List<Piece> tenue) {
    final neutres = tenue.every((p) => estNeutre(Color(p.couleur)));
    final noms = {for (final p in tenue) nomCouleur(Color(p.couleur))}.toList();
    final accord = noms.length == 1
        ? noms.single
        : '${noms.sublist(0, noms.length - 1).join(', ')} & ${noms.last}';
    final de = switch (_saison) {
      Saison.ete => 'd’été',
      Saison.automne => 'd’automne',
      Saison.hiver => 'd’hiver',
      Saison.printemps => 'de printemps',
    };
    return Stack(clipBehavior: Clip.none, children: [
      Positioned(
        left: 6,
        top: 46,
        child: _photo(
          angle: 0.07,
          largeur: 175,
          hauteur: 222,
          etiquette: 'TENUE DU JOUR',
          image: _composition(tenue),
        ),
      ),
      Positioned(
        left: 204,
        right: 14,
        top: 26,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('TENUE DU JOUR', style: _sans(12, 800, _citron)),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text('${neutres ? 'Classique' : 'Éclat'}\n$de',
                style: _serif(32, Colors.white)),
          ),
          const SizedBox(height: 10),
          Text(accord,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: _sans(13, 500, Colors.white)),
        ]),
      ),
      Positioned(
        left: 206,
        top: 192,
        child: Transform.rotate(
          angle: 0.1,
          child: _etiquette(neutres ? 'NEUTRES ✓' : 'ACCORD ✓', _rose),
        ),
      ),
      Positioned(left: 16, bottom: 12, child: _porterBouton(tenue)),
      if (_tenues.length > 1)
        Positioned(
          right: 16,
          bottom: 14,
          child: Container(
            decoration: _relief(Colors.white, 30),
            child: IconButton(
              tooltip: 'Autre tenue',
              color: _encre,
              icon: const Icon(Icons.shuffle),
              onPressed: () => setState(() => _i = (_i + 1) % _tenues.length),
            ),
          ),
        ),
    ]);
  }

  Widget _porterBouton(List<Piece> tenue) => _favoris.contains(cleTenue(tenue))
      ? _bouton('DANS TES FAVORIS', null, icone: Icons.check)
      : _bouton('JE LA PORTE', _porter);

  Widget _bouton(String texte, VoidCallback? action,
          {IconData icone = Icons.arrow_forward}) =>
      Semantics(
        button: true,
        child: GestureDetector(
          onTap: action,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 15),
            decoration: _relief(_citron, 30),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(texte, style: _sans(12, 800)),
              const SizedBox(width: 10),
              Icon(icone, size: 18, color: _encre),
            ]),
          ),
        ),
      );

  /// Les photos détourées de la tenue, posées à plat sur deux colonnes.
  Widget _composition(List<Piece> tenue) => Column(children: [
        for (var i = 0; i < tenue.length; i += 2)
          Expanded(
            child: Row(children: [
              for (final p in tenue.skip(i).take(2))
                Expanded(
                    child: SizedBox.expand(
                        child: Image.file(File(p.photoPath),
                            fit: BoxFit.contain))),
            ]),
          ),
      ]);

  /// Photo encadrée de blanc, penchée, avec son étiquette noire.
  Widget _photo(
          {required double angle,
          required double largeur,
          required double hauteur,
          required String etiquette,
          required Widget image}) =>
      Transform.rotate(
        angle: angle,
        child: Container(
          width: largeur,
          height: hauteur,
          padding: const EdgeInsets.all(7),
          decoration: _relief(Colors.white, 16),
          child: Stack(fit: StackFit.expand, children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: ColoredBox(color: const Color(0xFFF2F1EF), child: image),
            ),
            Positioned(
              left: 4,
              bottom: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                    color: _encre, borderRadius: BorderRadius.circular(20)),
                child: Text(etiquette, style: _sans(9, 800, _citron)),
              ),
            ),
          ]),
        ),
      );

  Widget _bandeau() {
    String n(int nombre, String mot) => '$nombre $mot${nombre > 1 ? 's' : ''}';
    final texte = '${n(_pieces.length, 'pièce')} ✦ '
        '${n(_tenues.length, 'tenue')} ✦ ${n(_favoris.length, 'favorite')} ✦ ';
    return Transform.rotate(
      angle: 0.045,
      child: SizedBox(
        height: 46,
        child: OverflowBox(
          maxWidth: MediaQuery.sizeOf(context).width + 60,
          child: Container(
            color: _encre,
            child: _Defile(texte: texte, style: _syne(20, _citron)),
          ),
        ),
      ),
    );
  }

  Widget _dernieres() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(children: [
          Row(children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text('Dernières entrées', style: _syne(19)),
              ),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: _encre),
              onPressed: () => _aller(const GardeRobe()),
              child: Text('TOUT VOIR →', style: _sans(12, 800)),
            ),
          ]),
          const SizedBox(height: 6),
          if (_pieces.isEmpty)
            Text('Ton dressing est vide.', style: _serif(20))
          else
            FittedBox(
              child: SizedBox(
                width: 364,
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (var i = 0; i < 3; i++)
                        i < _pieces.length
                            ? _derniere(
                                _pieces[i], const [0.08, -0.07, 0.05][i])
                            : const SizedBox(width: 104),
                    ]),
              ),
            ),
        ]),
      );

  Widget _derniere(Piece p, double angle) => Semantics(
        button: true,
        label: p.type.name,
        child: GestureDetector(
          onTap: () => _aller(FichePiece(piece: p)),
          child: _photo(
            angle: angle,
            largeur: 104,
            hauteur: 124,
            etiquette: p.type.name.toUpperCase(),
            image: Image.file(File(p.photoPath), fit: BoxFit.contain),
          ),
        ),
      );

  Widget _navigation() {
    Widget bouton(IconData icone, String nom, VoidCallback action,
            {Color? fond, Color couleur = _creme, double taille = 48}) =>
        Container(
          width: taille,
          height: taille,
          decoration: BoxDecoration(color: fond, shape: BoxShape.circle),
          child: IconButton(
              tooltip: nom,
              color: couleur,
              icon: Icon(icone),
              onPressed: action),
        );
    return Container(
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 10), // tient à 320 dp
      decoration: _relief(_encre, 40),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        bouton(Icons.home, 'Accueil', _charger, fond: _creme, couleur: _encre),
        bouton(
            Icons.checkroom, 'Ma garde-robe', () => _aller(const GardeRobe())),
        bouton(Icons.camera_alt, 'Ajouter une pièce',
            () => _aller(const EditionPiece()),
            fond: _citron, couleur: _encre, taille: 60),
        bouton(Icons.star, 'Tenues',
            () => _aller(EcranTenues(gardeRobe: _pieces))),
        bouton(Icons.favorite, 'Favoris',
            () => _aller(EcranTenues(gardeRobe: _pieces, favoris: true))),
      ]),
    );
  }
}

/// Texte qui défile en boucle, immobile si le système demande moins d'animations.
class _Defile extends StatefulWidget {
  final String texte;
  final TextStyle style;
  const _Defile({required this.texte, required this.style});

  @override
  State<_Defile> createState() => _DefileState();
}

class _DefileState extends State<_Defile> with SingleTickerProviderStateMixin {
  static const _vitesse = 40; // pixels par seconde
  late final _anim = AnimationController(vsync: this);

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mesure = TextPainter(
        text: TextSpan(text: widget.texte, style: widget.style),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context))
      ..layout();
    final motif = mesure.width;
    mesure.dispose();

    final duree = Duration(milliseconds: (motif * 1000 / _vitesse).round());
    if (MediaQuery.disableAnimationsOf(context)) {
      _anim.reset();
    } else if (!_anim.isAnimating || _anim.duration != duree) {
      _anim.duration = duree;
      _anim.repeat();
    }

    return LayoutBuilder(builder: (_, zone) {
      // Assez de copies pour couvrir la largeur pendant qu'une sort de l'écran.
      final copies = (zone.maxWidth / motif).ceil() + 1;
      return ClipRect(
        child: OverflowBox(
          alignment: Alignment.centerLeft,
          maxWidth: double.infinity,
          minHeight:
              0, // sinon le texte est étiré sur la bande et peint en haut
          child: AnimatedBuilder(
            animation: _anim,
            builder: (_, enfant) => Transform.translate(
                offset: Offset(-_anim.value * motif, 0), child: enfant),
            child: Text(widget.texte * copies,
                maxLines: 1,
                softWrap: false,
                semanticsLabel: widget.texte,
                style: widget.style),
          ),
        ),
      );
    });
  }
}
