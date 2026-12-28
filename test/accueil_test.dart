import 'dart:io';

import 'package:assortis/accueil.dart';
import 'package:assortis/couleurs.dart';
import 'package:assortis/models/piece.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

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

  test('nom de couleur le plus proche', () {
    expect(nomCouleur(const Color(0xFF1A2440)), 'marine');
    expect(nomCouleur(const Color(0xFFF0E6D2)), 'crème');
  });

  final pieces = [
    for (final (i, t)
        in [PieceType.haut, PieceType.bas, PieceType.chaussures].indexed)
      Piece(id: i + 1, type: t, couleur: 0xFF000000, photoPath: 'absente$i'),
  ];
  testWidgets('le bandeau défile, sauf si les animations sont coupées',
      (t) async {
    final bandeau = find.textContaining('0 pièce ✦');
    Future<double> deplacement() async {
      final avant = t.getTopLeft(bandeau).dx;
      await t.pump(const Duration(seconds: 1));
      return (t.getTopLeft(bandeau).dx - avant).abs();
    }

    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(411, 890);
    addTearDown(t.view.reset);
    final ecran = Accueil(charger: () async => (<Piece>[], <String>{}));
    await t.pumpWidget(MaterialApp(home: ecran));
    await t.pump();
    expect(await deplacement(), greaterThan(20));
    // Centré verticalement dans la bande.
    final bande = find.ancestor(of: bandeau, matching: find.byType(ClipRect));
    final boite = t.renderObject<RenderBox>(bandeau);
    final zone = t.renderObject<RenderBox>(bande.first);
    final milieu = boite.localToGlobal(boite.size.center(Offset.zero));
    expect(zone.globalToLocal(milieu).dy, closeTo(zone.size.height / 2, 1));

    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAllTestValues);
    await t.pump();
    expect(await deplacement(), 0);
  });

  // Un débordement de mise en page fait échouer le test.
  for (final taille in const [Size(411, 890), Size(320, 640)]) {
    for (final garde in [<Piece>[], pieces]) {
      testWidgets('accueil ${taille.width} avec ${garde.length} pièces',
          (t) async {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = taille;
        t.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(t.view.reset);
        addTearDown(t.platformDispatcher.clearAllTestValues);
        await t.pumpWidget(MaterialApp(
            home: Accueil(charger: () async => (garde, <String>{}))));
        await t.pump();
        expect(find.byTooltip('Ajouter une pièce'), findsOneWidget);
        expect(find.text(garde.isEmpty ? 'AJOUTER UNE PIÈCE' : 'JE LA PORTE'),
            findsOneWidget);
        if (garde.isNotEmpty) t.takeException(); // photos absentes
      });
    }
  }
}
