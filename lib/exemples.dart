// Vêtements d'exemple pour essayer l'app sans rien photographier.
// Proposés dans le profil en mode développement seulement (kDebugMode).
import 'dart:io';
import 'dart:ui';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'db.dart';
import 'models/piece.dart';

const _marque =
    'exemple'; // tag qui permet de les retirer sans toucher aux vraies

const _h = PieceType.haut, _b = PieceType.bas, _c = PieceType.chaussures;
const _p = Saison.printemps, _e = Saison.ete, _a = Saison.automne;
const _i = Saison.hiver;

/// (nom, type, couleur, saisons) ; aucune saison = toute l'année.
const vetementsExemple = <(String, PieceType, int, Set<Saison>)>[
  ('pull crème', _h, 0xFFEDE3CE, {_a, _i}),
  ('t-shirt blanc', _h, 0xFFF7F7F5, {}),
  ('t-shirt rouge', _h, 0xFFE53935, {_p, _e}),
  ('t-shirt bleu', _h, 0xFF1E88E5, {_p, _e}),
  ('jean marine', _b, 0xFF1E2A47, {}),
  ('pantalon gris', _b, 0xFF9E9E9E, {_a, _i, _p}),
  ('short vert', _b, 0xFF43A047, {_e}), // jure avec le rouge et le bleu
  ('robe moutarde', PieceType.robe, 0xFFD9A021, {_p, _e}),
  ('manteau marine', PieceType.veste, 0xFF1E2A47, {_a, _i}),
  ('veste beige', PieceType.veste, 0xFFD8C3A5, {_p, _a}),
  ('bottines marron', _c, 0xFF6B3F22, {_a, _i}),
  ('baskets blanches', _c, 0xFFF7F7F5, {}),
  ('sac terracotta', PieceType.accessoire, 0xFFC4532F, {}),
  ('écharpe rouge', PieceType.accessoire, 0xFFB3202A, {_i}),
];

bool estExemple(Piece p) => p.tags.contains(_marque);

Future<void> ajouterExemples() async {
  final dossier = Directory(
      p.join((await getApplicationDocumentsDirectory()).path, 'pieces'));
  await dossier.create(recursive: true);
  final maintenant = DateTime.now();
  for (final (i, (nom, type, couleur, saisons)) in vetementsExemple.indexed) {
    final photo = File(p.join(dossier.path, 'exemple_$i.png'));
    await photo.writeAsBytes(await dessiner(nom, type, Color(couleur)));
    await Db.ajouter(Piece(
      type: type,
      couleur: couleur,
      saisons: saisons,
      photoPath: photo.path,
      tags: [_marque, nom],
      ajouteLe: maintenant.subtract(Duration(minutes: i)), // garde l'ordre
    ));
  }
}

Future<void> retirerExemples() async {
  for (final piece in (await Db.toutes()).where(estExemple)) {
    await Db.supprimer(piece.id!);
    File(piece.photoPath).delete().ignore();
  }
}

/// Silhouette du vêtement en PNG à fond transparent, comme une photo détourée.
Future<List<int>> dessiner(String nom, PieceType type, Color couleur) async {
  final enregistreur = PictureRecorder();
  final toile = Canvas(enregistreur);
  final fond = Paint()..color = couleur;
  final trait = Paint()
    ..color = Color.lerp(couleur, const Color(0xFF000000), 0.35)!
    ..style = PaintingStyle.stroke
    ..strokeWidth = 5
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round;

  void forme(List<Offset> points) {
    final contour = Path()..addPolygon(points, true);
    toile
      ..drawPath(contour, fond)
      ..drawPath(contour, trait);
  }

  void ligne(double x1, double y1, double x2, double y2) =>
      toile.drawLine(Offset(x1, y1), Offset(x2, y2), trait);

  switch (type) {
    case PieceType.haut || PieceType.veste:
      final long = type == PieceType.veste, court = nom.startsWith('t-shirt');
      final bas = long ? 325.0 : 270.0, manche = court ? 130.0 : 235.0;
      forme([
        const Offset(115, 30),
        const Offset(150, 48),
        const Offset(185, 30),
        const Offset(235, 55),
        Offset(court ? 285 : 278, manche),
        Offset(court ? 245 : 240, manche + 14),
        const Offset(222, 120),
        Offset(222, bas),
        Offset(78, bas),
        const Offset(78, 120),
        Offset(court ? 55 : 60, manche + 14),
        Offset(court ? 15 : 22, manche),
        const Offset(65, 55),
      ]);
      if (long) {
        ligne(150, 48, 150, bas);
        ligne(115, 30, 150, 130);
        ligne(185, 30, 150, 130);
      }
    case PieceType.bas:
      final bas = nom.startsWith('short') ? 180.0 : 325.0;
      forme([
        const Offset(90, 25),
        const Offset(210, 25),
        Offset(228, bas),
        Offset(164, bas),
        const Offset(150, 110),
        Offset(136, bas),
        Offset(72, bas),
      ]);
      ligne(88, 48, 212, 48);
    case PieceType.robe:
      forme(const [
        Offset(110, 20),
        Offset(150, 65),
        Offset(190, 20),
        Offset(198, 130),
        Offset(250, 325),
        Offset(50, 325),
        Offset(102, 130),
      ]);
      ligne(102, 130, 198, 130);
    case PieceType.chaussures:
      final haut = nom.startsWith('bottines') ? 90.0 : 165.0;
      forme([
        Offset(45, haut),
        Offset(130, haut),
        const Offset(145, 195),
        const Offset(250, 225),
        const Offset(265, 265),
        const Offset(45, 265),
      ]);
      ligne(45, 247, 262, 247);
    case PieceType.accessoire when nom.startsWith('sac'):
      toile.drawArc(
          const Rect.fromLTWH(95, 50, 110, 160), 3.14, 3.14, false, trait);
      forme(const [
        Offset(60, 130),
        Offset(240, 130),
        Offset(262, 290),
        Offset(38, 290),
      ]);
      ligne(56, 175, 244, 175);
    case PieceType.accessoire:
      forme(const [
        Offset(120, 60),
        Offset(195, 60),
        Offset(195, 310),
        Offset(120, 310),
      ]);
      forme(const [
        Offset(75, 40),
        Offset(225, 40),
        Offset(210, 110),
        Offset(90, 110),
      ]);
  }
  final image = await enregistreur.endRecording().toImage(300, 340);
  final png = await image.toByteData(format: ImageByteFormat.png);
  image.dispose();
  return png!.buffer.asUint8List();
}
