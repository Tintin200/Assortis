import 'package:assortis/detection_type.dart';
import 'package:assortis/fiche_piece.dart';
import 'package:assortis/models/piece.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('la fiche montre les caractéristiques et la photo se zoome',
      (t) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(411, 840);
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
        home: FichePiece(
            piece: Piece(
                id: 1,
                type: PieceType.bas,
                couleur: 0xFF000000,
                saisons: {Saison.hiver},
                photoPath: 'absente.png',
                tags: ['laine'],
                ajouteLe: DateTime(2026, 12, 8)))));
    for (final texte in ['bas', 'hiver', 'laine', '08/12/2026']) {
      expect(find.text(texte), findsOneWidget);
    }

    final zone = find.byType(InteractiveViewer);
    double echelle() => t
        .widget<Transform>(
            find.descendant(of: zone, matching: find.byType(Transform)).first)
        .transform
        .getMaxScaleOnAxis();
    final c = t.getCenter(zone);
    final a = await t.startGesture(c - const Offset(20, 0));
    final b = await t.startGesture(c + const Offset(20, 0));
    await a.moveBy(const Offset(-60, 0));
    await b.moveBy(const Offset(60, 0));
    await t.pump();
    expect(echelle(), greaterThan(1.5));
    await a.moveBy(const Offset(70, 0));
    await b.moveBy(const Offset(-70, 0));
    await t.pump();
    expect(echelle(), closeTo(1, 0.01));
    await a.up();
    await b.up();
  });

  test('type détecté, scores mesurés sur de vraies pièces', () {
    expect(typeDepuisEtiquettes({'Shoe': .9, 'Leather': .6, 'Hat': .51}),
        PieceType.chaussures);
    expect(typeDepuisEtiquettes({'Jacket': .51, 'Shorts': .79, 'Jeans': .81}),
        PieceType.bas);
    expect(typeDepuisEtiquettes({'Paper': .8, 'Jacket': .53}), isNull);
  });
}
