import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'couleurs.dart';
import 'models/piece.dart';
import 'style.dart';

/// Écran « Étape 2/2 » de la maquette. L'affichage seul : l'état est dans EditionPiece.
class VueDetails extends StatelessWidget {
  final String etape; // en haut à droite
  final String labelBouton;
  final Widget photo;
  final PieceType type;
  final bool typeInconnu;
  final Color couleur;
  final List<Color> couleurs;
  final Set<Saison> saisons;
  final TextEditingController tags;
  final VoidCallback onRetour;
  final VoidCallback? onReprendre; // seulement en modification
  final ValueChanged<PieceType> onType;
  final ValueChanged<Saison> onSaison;
  final ValueChanged<Color> onCouleur;
  final VoidCallback onEnregistrer;

  const VueDetails({
    super.key,
    required this.etape,
    required this.labelBouton,
    required this.photo,
    required this.type,
    required this.typeInconnu,
    required this.couleur,
    required this.couleurs,
    required this.saisons,
    required this.tags,
    required this.onRetour,
    this.onReprendre,
    required this.onType,
    required this.onSaison,
    required this.onCouleur,
    required this.onEnregistrer,
  });

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: citron,
          body: SafeArea(
            bottom: false,
            child: CustomScrollView(slivers: [
              SliverToBoxAdapter(child: _haut()),
              SliverFillRemaining(hasScrollBody: false, child: _feuille()),
            ]),
          ),
        ),
      );

  Widget _haut() => Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 14, 36, 0),
          child: Row(children: [
            Container(
              decoration: relief(Colors.white, 30),
              child: IconButton(
                  tooltip: 'Retour',
                  color: encre,
                  icon: const Icon(Icons.arrow_back),
                  onPressed: onRetour),
            ),
            const Spacer(),
            Text(etape, style: sans(12, 800)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          // Dessiné à la taille de la maquette puis mis à l'échelle.
          child: FittedBox(
            child: SizedBox(
              width: 364,
              height: 286,
              child: Stack(clipBehavior: Clip.none, children: [
                Positioned(left: 58, top: 16, child: _carte()),
                Positioned(left: 292, top: 168, child: _pastille()),
              ]),
            ),
          ),
        ),
      ]);

  Widget _carte() => Transform.rotate(
        angle: 0.1,
        child: Container(
          width: 218,
          height: 240,
          padding: const EdgeInsets.all(8),
          decoration: relief(Colors.white, 18),
          child: Stack(fit: StackFit.expand, children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: ColoredBox(color: const Color(0xFFF2F1EF), child: photo),
            ),
            Positioned(
              left: 6,
              bottom: 6,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                    color: encre, borderRadius: BorderRadius.circular(20)),
                child:
                    Text(type.name.toUpperCase(), style: sans(10, 800, citron)),
              ),
            ),
            if (onReprendre != null)
              Positioned(
                right: 4,
                top: 4,
                child: IconButton.filled(
                    tooltip: 'Reprendre la photo',
                    style: IconButton.styleFrom(backgroundColor: encre),
                    color: citron,
                    icon: const Icon(Icons.camera_alt),
                    onPressed: onReprendre),
              ),
          ]),
        ),
      );

  Widget _pastille() => Column(children: [
        Container(
          width: 64,
          height: 64,
          decoration: BoxDecoration(
              color: couleur,
              shape: BoxShape.circle,
              border: Border.all(color: encre, width: 2)),
        ),
        const SizedBox(height: 2),
        Transform.rotate(
          angle: -0.12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: relief(Colors.white, 20),
            child:
                Text(nomCouleur(couleur).toUpperCase(), style: sans(10, 800)),
          ),
        ),
      ]);

  Widget _feuille() => Container(
        decoration: BoxDecoration(
          color: creme,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          border: Border.all(color: encre, width: 2),
        ),
        padding: const EdgeInsets.fromLTRB(24, 22, 24, 28),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('C’est un…', style: serif(30)),
          if (typeInconnu)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('Type non reconnu : vérifie ce choix.',
                  style: sans(12, 500)),
            ),
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final t in PieceType.values) _puce(t),
          ]),
          const SizedBox(height: 18),
          Text('Quand le porter ?', style: serif(21)),
          const SizedBox(height: 10),
          Row(children: [
            for (final s in Saison.values) ...[
              if (s.index > 0) const SizedBox(width: 10),
              Expanded(child: _saison(s)),
            ],
          ]),
          const SizedBox(height: 18),
          Text('Couleur', style: serif(21)),
          const SizedBox(height: 6),
          Wrap(children: [for (final c in couleurs) _echantillon(c)]),
          const SizedBox(height: 12),
          TextField(
            controller: tags,
            style: sans(14, 500),
            decoration: InputDecoration(
              labelText: 'Tags (séparés par des virgules)',
              labelStyle: sans(14, 500),
              filled: true,
              fillColor: Colors.white,
              enabledBorder: _bord,
              focusedBorder: _bord,
            ),
          ),
          const SizedBox(height: 18),
          Semantics(
            button: true,
            child: GestureDetector(
              onTap: onEnregistrer,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 19),
                alignment: Alignment.center,
                decoration: relief(encre, 32),
                child: Text(labelBouton, style: sans(12, 800, citron)),
              ),
            ),
          ),
        ]),
      );

  static final _bord = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: encre, width: 2));

  Widget _puce(PieceType t) {
    final choisi = t == type;
    return Semantics(
      button: true,
      selected: choisi,
      child: GestureDetector(
        onTap: () => onType(t),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          decoration: BoxDecoration(
              color: choisi ? encre : Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: encre, width: 2)),
          child: Text(t.name.toUpperCase(),
              style: sans(11, 800, choisi ? citron : encre)),
        ),
      ),
    );
  }

  Widget _saison(Saison s) {
    final (nom, fond) = switch (s) {
      Saison.printemps => ('PRINT.', rose),
      Saison.ete => ('ÉTÉ', const Color(0xFF9AD8FF)),
      Saison.automne => ('AUTOM.', const Color(0xFFFF6A2B)),
      Saison.hiver => ('HIVER', violet),
    };
    final choisie = saisons.contains(s);
    final texte = choisie && s == Saison.hiver ? Colors.white : encre;
    return Semantics(
      button: true,
      selected: choisie,
      child: GestureDetector(
        onTap: () => onSaison(s),
        child: Container(
          height: 70,
          decoration: relief(choisie ? fond : Colors.white, 16),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(choisie ? Icons.check : Icons.add, color: texte),
            const SizedBox(height: 4),
            FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(nom, style: sans(11, 800, texte))),
          ]),
        ),
      ),
    );
  }

  Widget _echantillon(Color c) {
    final choisie = c.value == couleur.value;
    return Semantics(
      button: true,
      selected: choisie,
      label: nomCouleur(c),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onCouleur(c),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Center(
            child: Container(
              width: choisie ? 40 : 30,
              height: choisie ? 40 : 30,
              decoration: BoxDecoration(
                  color: c,
                  shape: BoxShape.circle,
                  border: Border.all(color: encre, width: choisie ? 3 : 2)),
            ),
          ),
        ),
      ),
    );
  }
}
