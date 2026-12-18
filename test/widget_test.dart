import 'package:assortis/models/piece.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Piece survit à toMap/fromMap', () {
    final p = Piece(
      id: 3,
      type: PieceType.veste,
      couleur: 0xFF1E3A5F,
      saisons: {Saison.automne, Saison.hiver},
      photoPath: '/data/pieces/3.png',
      tags: ['laine', 'habillé'],
      ajouteLe: DateTime.fromMillisecondsSinceEpoch(1700000000000),
    );
    final q = Piece.fromMap(p.toMap());
    expect(q.id, 3);
    expect(q.type, PieceType.veste);
    expect(q.couleur, 0xFF1E3A5F);
    expect(q.saisons, {Saison.automne, Saison.hiver});
    expect(q.tags, ['laine', 'habillé']);
    expect(q.ajouteLe, p.ajouteLe);
  });

  test('saisons vides = toutes saisons', () {
    final q = Piece.fromMap(
        Piece(type: PieceType.haut, couleur: 0, photoPath: 'x').toMap());
    expect(q.saisons, isEmpty);
    expect(q.portableEn(Saison.ete), isTrue);
  });
}
