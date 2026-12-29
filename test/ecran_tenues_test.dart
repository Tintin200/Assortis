import 'dart:io';

import 'package:assortis/composants.dart';
import 'package:assortis/ecran_tenues.dart';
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

  late Set<String> favoris;
  setUp(() => favoris = {});

  Future<void> afficher(WidgetTester t, List<PieceType> types,
      {Size taille = const Size(411, 960),
      double police = 1,
      bool surFavoris = false}) async {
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
        home: EcranTenues(
            key: UniqueKey(),
            favoris: surFavoris,
            charger: () async => (pieces, {...favoris}),
            ajouterFavori: (c) async => favoris.add(c),
            retirerFavori: (c) async => favoris.remove(c))));
    await t.pump();
  }

  const deuxTenues = [PieceType.haut, PieceType.bas, PieceType.bas];
  final carte = find.textContaining('PIÈCES ·');

  testWidgets('glisser à droite garde la tenue et passe à la suivante',
      (t) async {
    await afficher(t, deuxTenues);
    expect(find.text('1/2'), findsOneWidget);
    await t.drag(carte, const Offset(200, 0));
    await t.pumpAndSettle();
    expect(favoris, hasLength(1));
    expect(find.text('2/2'), findsOneWidget);
  });

  testWidgets('glisser à gauche passe sans garder, un petit geste ne fait rien',
      (t) async {
    await afficher(t, deuxTenues);
    await t.drag(carte, const Offset(50, 0));
    await t.pumpAndSettle();
    expect(find.text('1/2'), findsOneWidget);
    await t.drag(carte, const Offset(-200, 0));
    await t.pumpAndSettle();
    expect(find.text('2/2'), findsOneWidget);
    expect(favoris, isEmpty);
  });

  testWidgets('les étiquettes agissent même hors de la carte', (t) async {
    await afficher(t, deuxTenues);
    await t.tapAt(t.getCenter(find.text('← PASSER')) - const Offset(28, 0));
    await t.pumpAndSettle();
    expect(find.text('2/2'), findsOneWidget);
    await t.tapAt(t.getCenter(find.text('GARDER →')) + const Offset(20, 0));
    await t.pumpAndSettle();
    expect(favoris, hasLength(1));
  });

  testWidgets('une favorite se retire avec le cœur', (t) async {
    favoris = {'1,2'};
    await afficher(t, [PieceType.haut, PieceType.bas], surFavoris: true);
    expect(find.text('GARDÉE ✓'), findsOneWidget);
    await t.tap(find.byTooltip('Retirer des favoris'));
    await t.pumpAndSettle();
    expect(favoris, isEmpty);
    expect(find.text('GARDER →'), findsOneWidget);
  });

  testWidgets('sans tenue, un message par cas', (t) async {
    await afficher(t, []);
    expect(find.text('Pas encore\nde tenue'), findsOneWidget);
    await t.tap(find.byTooltip('Favoris'));
    await t.pump();
    expect(find.text('Pas encore\nde favorite'), findsOneWidget);
  });

  for (final pointeur in [PointerDeviceKind.touch, PointerDeviceKind.mouse]) {
    testWidgets('les filtres glissent (${pointeur.name})', (t) async {
      await afficher(t, []);
      await t.pumpAndSettle();
      final avant = t.getCenter(find.text('AUTOMNE')).dx;
      await t.drag(find.text('AUTOMNE'), const Offset(-150, 0), kind: pointeur);
      await t.pumpAndSettle();
      expect(t.getCenter(find.text('AUTOMNE')).dx, lessThan(avant - 50));
    });
  }

  testWidgets('la pastille FAVORIS active est entièrement visible', (t) async {
    await afficher(t, [], taille: const Size(320, 640), surFavoris: true);
    await t.pumpAndSettle();
    expect(t.getTopRight(find.text('FAVORIS')).dx, lessThan(320));
    expect(find.text('Tenues').hitTestable(), findsOneWidget);
  });

  // Un débordement de mise en page fait échouer le test.
  for (final taille in const [Size(411, 890), Size(320, 640)]) {
    for (final types in const [
      [PieceType.robe],
      [
        PieceType.haut,
        PieceType.bas,
        PieceType.veste,
        PieceType.chaussures,
        PieceType.accessoire
      ],
    ]) {
      testWidgets(
          'tenues ${taille.width}, ${types.length} pièces, grande police',
          (t) async {
        await afficher(t, types, taille: taille, police: 1.3);
        expect(find.text('1/1'), findsOneWidget);
      });
    }
  }
}
