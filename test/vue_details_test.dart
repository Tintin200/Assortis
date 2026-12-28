import 'dart:io';

import 'package:assortis/couleurs.dart';
import 'package:assortis/models/piece.dart';
import 'package:assortis/vue_details.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final (famille, fichier) in [
      ('DMSans', 'DMSans'),
      ('InstrumentSerif', 'InstrumentSerif-Italic'),
    ]) {
      final octets = File('assets/fonts/$fichier.ttf').readAsBytesSync();
      await (FontLoader(famille)
            ..addFont(Future.value(ByteData.sublistView(octets))))
          .load();
    }
  });

  test('les nouvelles couleurs ont leur nom', () {
    expect(nomCouleur(const Color(0xFF9AD8FF)), 'bleu ciel');
    expect(nomCouleur(const Color(0xFFC4532F)), 'terracotta');
  });

  // Un débordement de mise en page fait échouer le test.
  for (final taille in const [Size(411, 890), Size(320, 600)]) {
    testWidgets('étape 2 en ${taille.width}', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = taille;
      t.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearAllTestValues);
      final actions = <Object>[];
      await t.pumpWidget(MaterialApp(
        home: VueDetails(
          etape: 'ÉTAPE 2/2',
          labelBouton: 'AJOUTER AU DRESSING',
          photo: const SizedBox(),
          type: PieceType.haut,
          typeInconnu: true,
          couleur: const Color(0xFFEDE3CE),
          couleurs: const [Color(0xFFEDE3CE), Color(0xFF121014)],
          saisons: const {Saison.hiver},
          tags: TextEditingController(),
          onRetour: () => actions.add('retour'),
          onType: actions.add,
          onSaison: actions.add,
          onCouleur: actions.add,
          onEnregistrer: () => actions.add('ok'),
        ),
      ));

      Future<void> toucher(Finder f) async {
        await t.ensureVisible(f);
        await t.pump();
        await t.tap(f);
      }

      await toucher(find.byTooltip('Retour'));
      await toucher(find.text('ROBE'));
      await toucher(find.text('ÉTÉ'));
      await toucher(find.bySemanticsLabel('noir'));
      await toucher(find.text('AJOUTER AU DRESSING'));
      expect(actions, [
        'retour',
        PieceType.robe,
        Saison.ete,
        const Color(0xFF121014),
        'ok',
      ]);
    });
  }
}
