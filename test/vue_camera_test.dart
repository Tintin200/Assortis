import 'dart:io';

import 'package:assortis/models/piece.dart';
import 'package:assortis/vue_camera.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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

  // Un débordement de mise en page fait échouer le test.
  for (final taille in const [Size(411, 890), Size(320, 600)]) {
    for (final etape in EtapeCamera.values) {
      testWidgets('caméra ${taille.width}, $etape', (t) async {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = taille;
        t.platformDispatcher.textScaleFactorTestValue = 1.3;
        addTearDown(t.view.reset);
        addTearDown(t.platformDispatcher.clearAllTestValues);
        final actions = <String>[];
        await t.pumpWidget(MaterialApp(
          home: VueCamera(
            titre: 'Nouvelle pièce',
            etape: etape,
            apercu: const SizedBox(),
            type: PieceType.haut,
            couleur: const Color(0xFFEDE3CE),
            detoure: true,
            flash: false,
            onFermer: () => actions.add('fermer'),
            onDeclencher: () => actions.add('photo'),
            onGalerie: () => actions.add('galerie'),
            onFlash: () => actions.add('flash'),
            onReprendre: () => actions.add('reprendre'),
            onContinuer: () => actions.add('continuer'),
          ),
        ));
        await t.pump(const Duration(milliseconds: 100));

        await t.tap(find.byTooltip('Fermer'));
        switch (etape) {
          case EtapeCamera.visee:
            await t.tap(find.bySemanticsLabel('Prendre la photo'));
            await t.tap(find.byIcon(Icons.photo_library));
            await t.tap(find.byTooltip('Activer le flash'));
            expect(actions, ['fermer', 'photo', 'galerie', 'flash']);
          case EtapeCamera.analyse:
            await t.tap(find.bySemanticsLabel('Prendre la photo'));
            expect(actions, ['fermer']); // inactif pendant l'analyse
          case EtapeCamera.resultat:
            expect(find.text('Haut · crème'), findsOneWidget);
            await t.tap(find.byTooltip('Reprendre'));
            await t.tap(find.bySemanticsLabel('Continuer'));
            expect(actions, ['fermer', 'reprendre', 'continuer']);
        }
      });
    }
  }
}
