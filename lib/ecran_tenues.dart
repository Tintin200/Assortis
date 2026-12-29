import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'composants.dart';
import 'db.dart';
import 'edition_piece.dart';
import 'garde_robe.dart';
import 'models/piece.dart';
import 'style.dart';
import 'tenues.dart';

/// Suggestions de tenues : glisser à droite garde la tenue, à gauche la passe.
class EcranTenues extends StatefulWidget {
  final bool favoris; // ouvrir directement sur les favoris
  final Future<Donnees> Function() charger;
  final Future<void> Function(String cle) ajouterFavori, retirerFavori;
  const EcranTenues(
      {super.key,
      this.favoris = false,
      this.charger = Db.donnees,
      this.ajouterFavori = Db.ajouterFavori,
      this.retirerFavori = Db.retirerFavori});

  @override
  State<EcranTenues> createState() => _EcranTenuesState();
}

class _EcranTenuesState extends State<EcranTenues>
    with SingleTickerProviderStateMixin {
  late Saison? _saison =
      widget.favoris ? null : saisonDe(DateTime.now()); // null = favoris
  List<Piece> _pieces = [];
  Set<String> _favoris = {};
  List<List<Piece>>? _tenues; // null = pas encore chargées
  int _i = 0;

  /// Décalage horizontal de la carte, au doigt puis animé.
  late final _dx = AnimationController.unbounded(vsync: this, value: 0);
  bool _sort = false; // la carte est en train de quitter l'écran

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void dispose() {
    _dx.dispose();
    super.dispose();
  }

  Future<void> _charger() async {
    final (pieces, favoris) = await widget.charger();
    if (!mounted) return;
    setState(() {
      _pieces = pieces;
      _favoris = favoris;
      _generer();
    });
  }

  void _generer() {
    final saison = _saison;
    _tenues = saison == null
        ? tenuesFavorites(_pieces, _favoris)
        : tenues(_pieces, saison);
    _i = 0;
  }

  void _choisir(Saison? s) => setState(() {
        _saison = s;
        _generer();
      });

  Future<void> _aller(Widget ecran) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => ecran));
    _charger(); // la garde-robe a pu changer
  }

  /// Fait sortir la carte (sens : 1 = droite, -1 = gauche) puis montre la suivante.
  Future<void> _suivante(int sens) async {
    if (_sort) return;
    _sort = true;
    await _dx.animateTo(sens * 480,
        duration: const Duration(milliseconds: 220), curve: Curves.easeIn);
    _sort = false;
    _dx.value = 0;
    final n = _tenues?.length ?? 0;
    if (n > 0) setState(() => _i = (_i + 1) % n);
  }

  Future<void> _garder(String cle) async {
    if (_sort) return;
    _suivante(1);
    if (_favoris.contains(cle)) return;
    await widget.ajouterFavori(cle);
    if (mounted) setState(() => _favoris = {..._favoris, cle});
  }

  Future<void> _retirer(String cle) async {
    if (_sort) return;
    await widget.retirerFavori(cle);
    // La tenue reste affichée, pour pouvoir la garder à nouveau.
    if (mounted) setState(() => _favoris = {..._favoris}..remove(cle));
  }

  void _lacher(DragEndDetails d, String cle) {
    if (_sort) return;
    final elan = d.primaryVelocity ?? 0;
    // Un élan contraire au déplacement annule le geste.
    if (_dx.value > 100 && elan > -300 || _dx.value > 20 && elan > 700) {
      _garder(cle);
    } else if (_dx.value < -100 && elan < 300 ||
        _dx.value < -20 && elan < -700) {
      _suivante(-1);
    } else {
      _dx.animateTo(0,
          duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    final toutes = _tenues;
    final tenue = toutes == null || toutes.isEmpty ? null : toutes[_i];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: creme,
        body: SafeArea(
          child: Stack(children: [
            ListView(
              padding: const EdgeInsets.only(top: 20, bottom: 110),
              children: [
                _entete(tenue == null ? null : '${_i + 1}/${toutes!.length}'),
                const SizedBox(height: 16),
                _saisons(),
                const SizedBox(height: 4),
                if (toutes != null) _pile(tenue),
                if (tenue != null) _actions(cleTenue(tenue)),
              ],
            ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 12,
              child: BarreNavigation(
                actif: _saison == null ? Onglet.favoris : Onglet.tenues,
                onAccueil: () => Navigator.popUntil(context, (r) => r.isFirst),
                onGardeRobe: () => _aller(const GardeRobe()),
                onAjouter: () => _aller(const EditionPiece()),
                onTenues: () => _choisir(saisonDe(DateTime.now())),
                onFavoris: () => _choisir(null),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _entete(String? position) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text('Tenues', style: syne(55).copyWith(height: 1)),
              ),
            ),
            if (position != null)
              Padding(
                padding: const EdgeInsets.only(left: 12, bottom: 8),
                child: Text(position, style: syne(18, encre, 700)),
              ),
          ]),
          const SizedBox(height: 4),
          Text('— glisse pour choisir.', style: serif(21)),
        ]),
      );

  Widget _saisons() => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 22),
        child: Row(children: [
          for (final s in const [
            Saison.hiver,
            Saison.automne,
            Saison.printemps,
            Saison.ete,
          ]) ...[
            Pastille(nomSaison(s).toUpperCase(),
                active: s == _saison, onTap: () => _choisir(s)),
            const SizedBox(width: 8),
          ],
          Pastille('FAVORIS',
              active: _saison == null, onTap: () => _choisir(null)),
        ]),
      );

  // shortcut: comme sur l'accueil, pile dessinée à la taille de la maquette puis
  // mise à l'échelle ; le texte n'y suit pas la taille de police du système.
  Widget _pile(List<Piece>? tenue) {
    Widget fond(double x, double y, double angle, Color couleur) => Positioned(
          left: x,
          top: y,
          child: Transform.rotate(
            angle: angle,
            child: Container(
              width: 312,
              height: 440,
              decoration: BoxDecoration(
                color: couleur,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: encre, width: 2),
              ),
            ),
          ),
        );
    final cle = tenue == null ? null : cleTenue(tenue);
    final pile = SizedBox(
      width: 412,
      height: 546,
      child: Stack(clipBehavior: Clip.none, children: [
        fond(101, 18, -0.11, rose),
        fond(13, 87, 0.12, ciel),
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _dx,
            builder: (_, carte) => Transform.translate(
              offset: Offset(_dx.value, 0),
              child: Transform.rotate(angle: _dx.value / 1500, child: carte),
            ),
            child: tenue == null ? _sansTenue() : _carte(tenue, cle!),
          ),
        ),
      ]),
    );
    return FittedBox(
      fit: BoxFit.fitWidth,
      child: MediaQuery.withNoTextScaling(
        child: cle == null
            ? pile
            : GestureDetector(
                onHorizontalDragUpdate: (d) {
                  if (!_sort) _dx.value += d.delta.dx;
                },
                onHorizontalDragEnd: (d) => _lacher(d, cle),
                child: pile,
              ),
      ),
    );
  }

  static const _cadre = Rect.fromLTWH(40, 44, 331, 452);

  Widget _sansTenue() => Stack(children: [
        Positioned.fromRect(
          rect: _cadre,
          child: Container(
            padding: const EdgeInsets.all(28),
            decoration: relief(violet, 28),
            child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      _saison == null
                          ? 'Pas encore\nde favorite'
                          : 'Pas encore\nde tenue',
                      style: serif(36, Colors.white)),
                  const SizedBox(height: 12),
                  Text(
                      _saison == null
                          ? 'Garde une tenue avec le cœur, '
                              'tu la retrouveras ici.'
                          : 'Ajoute un haut et un bas, ou une robe, '
                              'de saison et aux couleurs accordées.',
                      style: sans(14, 500, Colors.white)),
                ]),
          ),
        ),
      ]);

  Widget _carte(List<Piece> tenue, String cle) {
    final n = tenue.where((p) => p.type != PieceType.accessoire).length;
    final details = [
      '$n pièce${n > 1 ? 's' : ''}',
      if (n < tenue.length) ' + accessoire',
      ' · ${couleursTenue(tenue).join(', ')}',
    ].join();
    // Les étiquettes dépassent de la carte : tout est posé sur la pile entière,
    // sinon la partie qui dépasse ne réagirait pas au toucher.
    return Stack(children: [
      Positioned.fromRect(
          rect: _cadre, child: DecoratedBox(decoration: relief(violet, 28))),
      ..._photos(tenue),
      Positioned(
        left: 60,
        width: 291,
        top: 406,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(titreTenue(tenue, _saison), style: serif(31, Colors.white)),
          const SizedBox(height: 11),
          Text(details.toUpperCase(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: sans(10.5, 700, citron).copyWith(letterSpacing: 0.5)),
        ]),
      ),
      _pose(const Offset(301, 394), 0.12,
          Etiquette(estClassique(tenue) ? 'NEUTRES ✓' : 'ACCORD ✓', citron)),
      _pose(const Offset(55, 379), 0.17,
          _bouton('← PASSER', Colors.white, () => _suivante(-1))),
      _pose(
          const Offset(366, 277),
          -0.15,
          _bouton(_favoris.contains(cle) ? 'GARDÉE ✓' : 'GARDER →', citron,
              () => _garder(cle))),
    ]);
  }

  /// Pose un élément penché, centré sur un point de la pile.
  Widget _pose(Offset centre, double angle, Widget enfant) => Positioned(
        left: centre.dx,
        top: centre.dy,
        child: FractionalTranslation(
          translation: const Offset(-0.5, -0.5),
          child: Transform.rotate(angle: angle, child: enfant),
        ),
      );

  Widget _bouton(String texte, Color fond, VoidCallback action) => Semantics(
        button: true,
        child: GestureDetector(
            onTap: action, child: Etiquette(texte, fond, taille: 10.5)),
      );

  /// Veste et chaussures à gauche, haut et bas (ou robe) à droite.
  /// L'accessoire prend la place libre à gauche ; sinon il n'est que cité.
  List<Widget> _photos(List<Piece> tenue) {
    final par = {for (final p in tenue) p.type: p};
    final robe = par[PieceType.robe];
    final chaussures = par[PieceType.chaussures];
    final accessoire = par[PieceType.accessoire];
    final grande = par[PieceType.veste] ?? accessoire;
    final petite = chaussures ?? (grande == accessoire ? null : accessoire);
    final gauche = [grande, petite].nonNulls.length;
    final x = gauche == 0 ? 205.0 : 280.0; // rien à gauche : on centre

    Widget photo(Piece p, Offset centre, Size taille, double angle) =>
        Positioned(
          left: centre.dx - taille.width / 2,
          top: centre.dy - taille.height / 2,
          child: PhotoEncadree(
            angle: angle,
            largeur: taille.width,
            hauteur: taille.height,
            etiquette: p.type.name.toUpperCase(),
            tailleEtiquette: 10.5,
            image: Image.file(File(p.photoPath), fit: BoxFit.contain),
          ),
        );
    return [
      if (grande != null)
        photo(grande, Offset(118, gauche == 1 ? 215 : 157),
            const Size(139, 165), 0.1),
      if (petite != null)
        photo(petite, Offset(132, gauche == 1 ? 215 : 300),
            const Size(123, 109), -0.1),
      if (robe != null)
        photo(robe, Offset(x, 206), const Size(135, 250), -0.05)
      else ...[
        photo(par[PieceType.haut]!, Offset(x + 6, 124), const Size(123, 138),
            -0.08),
        photo(par[PieceType.bas]!, Offset(x - 6, 289), const Size(115, 160),
            0.05),
      ],
    ];
  }

  Widget _actions(String cle) {
    Widget rond(IconData icone, String nom, Color fond, double taille,
            VoidCallback action) =>
        Container(
          width: taille,
          height: taille,
          decoration: relief(fond, taille / 2),
          child: IconButton(
              tooltip: nom,
              color: encre,
              iconSize: taille * 0.44,
              icon: Icon(icone),
              onPressed: action),
        );
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      rond(Icons.close, 'Passer', Colors.white, 56, () => _suivante(-1)),
      const SizedBox(width: 22),
      _favoris.contains(cle)
          ? rond(Icons.heart_broken, 'Retirer des favoris', rose, 72,
              () => _retirer(cle))
          : rond(Icons.favorite, 'Garder dans les favoris', rose, 72,
              () => _garder(cle)),
      const SizedBox(width: 22),
      rond(Icons.shuffle, 'Mélanger', citron, 56, () {
        if (_sort) return;
        setState(() {
          _tenues!.shuffle();
          _i = 0;
        });
      }),
    ]);
  }
}
