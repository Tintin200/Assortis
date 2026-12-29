import 'dart:io';

import 'package:assortis/composants.dart';
import 'package:assortis/garde_robe.dart';
import 'package:assortis/models/piece.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // Vraies polices : celle des tests est bien plus large et fausse les débordements.
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final (famille, fichier) in [
      ('Syne', 'Syne'),
      ('DMSans', 'DMSans'),
      ('InstrumentSerif', 'InstrumentSerif-Italic'),
    ]) {
      final octets = File('assets/fonts/$fichier.ttf').readAsBytesSync();
      await (FontLoader(famille)
            ..addFont(Future.value(ByteData.sublistView(octets))))
          .load();
    }
  });

  Future<void> afficher(WidgetTester t, List<PieceType> types,
      {Size taille = const Size(411, 1400), double police = 1}) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = taille;
    t.platformDispatcher.textScaleFactorTestValue = police;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    final pieces = [
      for (final (i, type) in types.indexed)
        Piece(
            id: i + 1, type: type, couleur: 0xFF000000, photoPath: 'absente$i')
    ];
    await t.pumpWidget(MaterialApp(
        scrollBehavior: const DefilementPartout(),
        home: GardeRobe(charger: () async => pieces)));
    await t.pump();
  }

  testWidgets('chaque type est rangé sur son portant', (t) async {
    await afficher(t, [...PieceType.values, PieceType.haut]);
    for (final titre in ['Hauts', 'Bas & robes', 'Pieds & sacs', 'Vestes']) {
      expect(find.text(titre), findsOneWidget);
    }
    expect(find.text('7'), findsOneWidget);
    expect(find.text('2 PIÈCES →'), findsNWidgets(3));
    expect(find.text('1 PIÈCE →'), findsOneWidget);
  });

  testWidgets('une pastille filtre par type, TOUT remet tout', (t) async {
    await afficher(t, PieceType.values);
    await t.tap(find.text('ROBES'));
    await t.pump();
    expect(find.text('Robes'), findsOneWidget);
    expect(find.text('ROBE'), findsOneWidget);
    expect(find.text('BAS'), findsOneWidget); // la pastille, plus l'étiquette
    expect(find.text('Hauts'), findsNothing);
    await t.tap(find.text('TOUT'));
    await t.pump();
    expect(find.text('Hauts'), findsOneWidget);
  });

  testWidgets('« n pièces → » déplie tout le portant', (t) async {
    await afficher(t, [
      for (var i = 0; i < 7; i++) i.isEven ? PieceType.bas : PieceType.robe,
      PieceType.haut
    ]);
    await t.tap(find.text('7 PIÈCES →'));
    await t.pump();
    expect(find.text('Bas & robes'), findsOneWidget);
    expect(find.text('ROBE'), findsNWidgets(3));
    expect(find.text('BAS'), findsNWidgets(5)); // 4 étiquettes et la pastille
    expect(find.text('Hauts'), findsNothing);
  });

  testWidgets('messages quand il n’y a rien à montrer', (t) async {
    await afficher(t, []);
    expect(find.textContaining('Ton dressing est vide'), findsOneWidget);
  });

  testWidgets('filtre sans pièce', (t) async {
    await afficher(t, [PieceType.haut]);
    await t.tap(find.text('ROBES'));
    await t.pump();
    expect(find.textContaining('Rien sur ce portant'), findsOneWidget);
  });

  for (final pointeur in [PointerDeviceKind.touch, PointerDeviceKind.mouse]) {
    testWidgets('les filtres glissent (${pointeur.name})', (t) async {
      await afficher(t, []);
      await t.pumpAndSettle();
      final avant = t.getCenter(find.text('BAS')).dx;
      await t.drag(find.text('BAS'), const Offset(-150, 0), kind: pointeur);
      await t.pumpAndSettle();
      expect(t.getCenter(find.text('BAS')).dx, lessThan(avant - 50));
    });
  }

  // Un débordement de mise en page fait échouer le test.
  for (final taille in const [Size(411, 890), Size(320, 640)]) {
    testWidgets('garde-robe ${taille.width}, grande police', (t) async {
      await afficher(t, PieceType.values, taille: taille, police: 1.3);
      expect(find.byTooltip('Ajouter une pièce'), findsOneWidget);
    });
  }
}
