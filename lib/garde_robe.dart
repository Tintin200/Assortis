import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'composants.dart';
import 'db.dart';
import 'ecran_tenues.dart';
import 'edition_piece.dart';
import 'fiche_piece.dart';
import 'models/piece.dart';
import 'style.dart';

/// Un portant de la garde-robe : son titre, ses types de pièces, sa couleur.
typedef _Portant = ({String titre, Set<PieceType> types, Color couleur});

const _portants = <_Portant>[
  (titre: 'Hauts', types: {PieceType.haut}, couleur: citron),
  (
    titre: 'Bas & robes',
    types: {PieceType.bas, PieceType.robe},
    couleur: Color(0xFFA3D4FF)
  ),
  (
    titre: 'Pieds & sacs',
    types: {PieceType.chaussures, PieceType.accessoire},
    couleur: Color(0xFFF0743E)
  ),
  // Absent de la partie visible de la maquette, qui a pourtant un filtre VESTES.
  (titre: 'Vestes', types: {PieceType.veste}, couleur: rose),
];

String _pluriel(PieceType t) => switch (t) {
      PieceType.haut => 'hauts',
      PieceType.bas => 'bas',
      PieceType.robe => 'robes',
      PieceType.veste => 'vestes',
      PieceType.chaussures => 'chaussures',
      PieceType.accessoire => 'accessoires',
    };

const _marge = 24.0;
const _largeurCarte = 104.0;
const _ecart = 16.0;

class GardeRobe extends StatefulWidget {
  final Future<List<Piece>> Function() charger;
  const GardeRobe({super.key, this.charger = Db.toutes});

  @override
  State<GardeRobe> createState() => _GardeRobeState();
}

class _GardeRobeState extends State<GardeRobe> {
  List<Piece>? _pieces; // null = pas encore chargées
  Set<PieceType> _filtre = {}; // vide = tout

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    final pieces = await widget.charger();
    if (mounted) setState(() => _pieces = pieces);
  }

  Future<void> _aller(Widget ecran) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => ecran));
    _charger(); // une pièce a pu être ajoutée, modifiée ou supprimée
  }

  Future<void> _supprimer(Piece p) async {
    if (await supprimerPiece(context, p)) _charger();
  }

  @override
  Widget build(BuildContext context) {
    final pieces = _pieces ?? const <Piece>[];
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: creme,
        body: SafeArea(
          child: Stack(children: [
            ListView(
              padding: const EdgeInsets.only(top: 20, bottom: 110),
              children: [
                _entete(pieces.length),
                const SizedBox(height: 34),
                _filtres(),
                const SizedBox(height: 12),
                if (_pieces != null) ..._rayons(pieces),
              ],
            ),
            Positioned(
              left: 20,
              right: 20,
              bottom: 12,
              child: BarreNavigation(
                actif: Onglet.gardeRobe,
                onAccueil: () => Navigator.popUntil(context, (r) => r.isFirst),
                onGardeRobe: () => setState(() => _filtre = {}),
                onAjouter: () => _aller(const EditionPiece()),
                onTenues: () => _aller(EcranTenues(gardeRobe: pieces)),
                onFavoris: () =>
                    _aller(EcranTenues(gardeRobe: pieces, favoris: true)),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _entete(int nombre) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: _marge),
        child: Stack(clipBehavior: Clip.none, children: [
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text('Dressing', style: syne(55).copyWith(height: 1)),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(right: 66), // place de la pastille
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text('— rangé par portant, comme chez toi.',
                    style: serif(21)),
              ),
            ),
          ]),
          Positioned(
            right: -4,
            bottom: -28,
            child: Transform.rotate(
              angle: -0.12,
              child: Semantics(
                label: 'Nombre de pièces',
                child: Container(
                  width: 56,
                  height: 56,
                  padding: const EdgeInsets.all(8),
                  alignment: Alignment.center,
                  decoration: relief(rose, 28),
                  child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text('$nombre', style: syne(20, encre, 700))),
                ),
              ),
            ),
          ),
        ]),
      );

  Widget _filtres() => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: _marge - 2),
        child: Row(children: [
          _pastille('TOUT', _filtre.isEmpty, {}),
          for (final t in const [
            PieceType.haut,
            PieceType.bas,
            PieceType.robe,
            PieceType.veste,
            PieceType.chaussures,
            PieceType.accessoire,
          ]) ...[
            const SizedBox(width: 8),
            _pastille(_pluriel(t).toUpperCase(), _filtre.contains(t), {t}),
          ],
        ]),
      );

  Widget _pastille(String texte, bool active, Set<PieceType> filtre) =>
      Semantics(
        button: true,
        selected: active,
        child: GestureDetector(
          onTap: () => setState(() => _filtre = filtre),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 10),
            decoration: BoxDecoration(
              color: active ? encre : Colors.white,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: encre, width: 2),
            ),
            child: Text(texte,
                style: sans(12, 800, active ? citron : encre)
                    .copyWith(letterSpacing: 0.5)),
          ),
        ),
      );

  List<Widget> _rayons(List<Piece> pieces) {
    final rayons = [
      for (final (i, p) in _portants.indexed)
        if (pieces
                .where((x) =>
                    p.types.contains(x.type) &&
                    (_filtre.isEmpty || _filtre.contains(x.type)))
                .toList()
            case final siennes when siennes.isNotEmpty)
          _rayon(i, p, siennes),
    ];
    if (rayons.isNotEmpty) return rayons;
    return [
      Padding(
        padding: const EdgeInsets.all(_marge),
        child: Text(
            pieces.isEmpty
                ? 'Ton dressing est vide. Ajoute une première pièce '
                    'avec l’appareil photo.'
                : 'Rien sur ce portant pour l’instant.',
            style: serif(24)),
      ),
    ];
  }

  Widget _rayon(int rang, _Portant portant, List<Piece> pieces) {
    final n = pieces.length;
    final compte = '$n PIÈCE${n > 1 ? 'S' : ''}';
    final discret = encre.withOpacity(0.6);
    final style = sans(11, 700, discret).copyWith(letterSpacing: 0.5);
    // Titre exact quand un seul type d'un portant mixte est filtré.
    final titre = _filtre.length == 1
        ? '${_pluriel(_filtre.single)[0].toUpperCase()}'
            '${_pluriel(_filtre.single).substring(1)}'
        : portant.titre;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: _marge - 2),
        child: Row(children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(titre, style: syne(20, encre, 700)),
            ),
          ),
          if (_filtre.isEmpty)
            TextButton(
              style: TextButton.styleFrom(
                  foregroundColor: encre,
                  padding: EdgeInsets.zero,
                  minimumSize: const Size(48, 40),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap),
              onPressed: () => setState(() => _filtre = portant.types),
              child: Text('$compte →', style: style),
            )
          else
            SizedBox(
                height: 40, child: Center(child: Text(compte, style: style))),
        ]),
      ),
      if (_filtre.isEmpty)
        _tringle(rang, portant.couleur, pieces)
      else
        // Portant filtré : tout est visible, réparti sur plusieurs tringles.
        LayoutBuilder(builder: (_, zone) {
          final parLigne = max(
              1,
              (zone.maxWidth - 2 * _marge + _ecart) ~/
                  (_largeurCarte + _ecart));
          return Column(children: [
            for (var i = 0; i < n; i += parLigne)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _tringle(rang + i ~/ parLigne, portant.couleur,
                    pieces.sublist(i, min(i + parLigne, n))),
              ),
          ]);
        }),
    ]);
  }

  /// Une tringle et ses pièces suspendues, qui défilent horizontalement.
  Widget _tringle(int rang, Color couleur, List<Piece> pieces) => SizedBox(
        height: 160,
        child: Stack(children: [
          Positioned(
            left: -33,
            top: 10,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(color: couleur, shape: BoxShape.circle),
            ),
          ),
          const Positioned(
              left: 0,
              right: 0,
              top: 8,
              height: 4,
              child: ColoredBox(color: encre)),
          ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: _marge),
            itemCount: pieces.length,
            separatorBuilder: (_, __) => const SizedBox(width: _ecart),
            itemBuilder: (_, i) =>
                _suspendue(pieces[i], (rang + i).isEven ? 0.045 : -0.045),
          ),
        ]),
      );

  Widget _suspendue(Piece p, double angle) => Semantics(
        button: true,
        label: p.type.name,
        child: GestureDetector(
          onTap: () => _aller(FichePiece(piece: p)),
          onLongPress: () => _supprimer(p),
          child: Column(children: [
            const CustomPaint(size: Size(12, 19), painter: _Crochet()),
            // Carte de taille fixe : l'étiquette ne suit pas la police du système.
            MediaQuery.withNoTextScaling(
              child: PhotoEncadree(
                angle: angle,
                etiquette: p.type.name.toUpperCase(),
                image: Image.file(File(p.photoPath), fit: BoxFit.contain),
              ),
            ),
          ]),
        ),
      );
}

/// Crochet de cintre passé par-dessus la tringle.
class _Crochet extends CustomPainter {
  const _Crochet();

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    canvas.drawPath(
        Path()
          ..moveTo(x - 3, 4)
          ..arcToPoint(Offset(x, 7),
              radius: const Radius.circular(3), largeArc: true)
          ..lineTo(x, size.height),
        Paint()
          ..color = encre
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(_Crochet ancien) => false;
}
