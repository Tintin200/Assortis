import 'dart:typed_data';
import 'dart:ui';

import 'package:assortis/couleurs.dart';
import 'package:assortis/models/piece.dart';
import 'package:assortis/tenues.dart';
import 'package:flutter_test/flutter_test.dart';

Piece piece(PieceType t, int c, [Set<Saison> s = const {}]) =>
    Piece(type: t, couleur: c, saisons: s, photoPath: '');

const rouge = 0xFFE53935,
    vert = 0xFF43A047,
    orange = 0xFFFB8C00,
    bleuVif = 0xFF1E88E5;
const noir = 0xFF000000, blanc = 0xFFFFFFFF, marine = 0xFF1E3A5F;

void main() {
  test('neutres', () {
    for (final c in [noir, blanc, marine, 0xFF808080, 0xFFD8C3A5]) {
      expect(estNeutre(Color(c)), isTrue, reason: c.toRadixString(16));
    }
    expect(estNeutre(const Color(rouge)), isFalse);
  });

  test('accords', () {
    expect(sAccordent(const Color(rouge), const Color(noir)), isTrue);
    expect(sAccordent(const Color(rouge), const Color(orange)),
        isTrue); // analogues
    expect(sAccordent(const Color(orange), const Color(bleuVif)),
        isTrue); // complémentaires
    expect(sAccordent(const Color(rouge), const Color(bleuVif)), isFalse);
  });

  test('saisons', () {
    expect(saisonDe(DateTime(2026, 12, 15)), Saison.hiver);
    expect(saisonDe(DateTime(2026, 7, 1)), Saison.ete);
  });

  test('tenues : bases, chaussures, couleurs, saison', () {
    final garde = [
      piece(PieceType.haut, rouge),
      piece(PieceType.haut, blanc),
      piece(PieceType.bas, bleuVif),
      piece(PieceType.robe, vert, {Saison.ete}),
      piece(PieceType.chaussures, noir),
    ];
    final ete = tenues(garde, Saison.ete);
    // blanc+bleu, robe verte ; rouge+bleu refusé
    expect(ete.length, 2);
    expect(ete.every((t) => t.last.type == PieceType.chaussures), isTrue);
    // la robe d'été disparaît en printemps
    expect(tenues(garde, Saison.printemps).length, 1);
  });

  test('veste obligatoire quand il fait froid, si on en a', () {
    final garde = [
      piece(PieceType.haut, blanc),
      piece(PieceType.bas, noir),
      piece(PieceType.veste, marine),
    ];
    expect(tenues(garde, Saison.hiver).single.first.type, PieceType.veste);
    expect(tenues(garde, Saison.printemps).length, 2); // avec ou sans
    expect(tenues(garde, Saison.ete).single.length, 2);
  });

  test('accessoire ajouté seulement si sa couleur s\'accorde', () {
    final base = [piece(PieceType.haut, rouge), piece(PieceType.bas, noir)];
    final avec =
        tenues([...base, piece(PieceType.accessoire, orange)], Saison.ete);
    expect(avec.single.last.type, PieceType.accessoire);
    final sans =
        tenues([...base, piece(PieceType.accessoire, bleuVif)], Saison.ete);
    expect(sans.single.length, 2);
  });

  test('couleur dominante ignore le fond transparent', () {
    final px = <int>[
      for (var i = 0; i < 10; i++) ...[0, 0, 0, 0], // fond
      for (var i = 0; i < 3; i++) ...[200, 30, 30, 255],
      ...[10, 200, 10, 255],
    ];
    expect(couleurDominante(Uint8List.fromList(px)), const Color(0xFFC81E1E));
    expect(couleurDominante(Uint8List(8)), isNull);
  });
}
