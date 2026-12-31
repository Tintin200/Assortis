// Éléments de la maquette communs à plusieurs écrans.
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import 'style.dart';

/// Fait glisser les listes avec tout pointeur : Flutter ignore la souris par
/// défaut, ce qui les bloque dans un émulateur.
class DefilementPartout extends MaterialScrollBehavior {
  const DefilementPartout();

  @override
  Set<PointerDeviceKind> get dragDevices => PointerDeviceKind.values.toSet();
}

/// Photo encadrée de blanc, penchée, avec son étiquette noire.
class PhotoEncadree extends StatelessWidget {
  final double angle, largeur, hauteur;
  final String etiquette;
  final double tailleEtiquette;
  final Widget image;
  const PhotoEncadree(
      {super.key,
      required this.angle,
      this.largeur = 104,
      this.hauteur = 124,
      required this.etiquette,
      this.tailleEtiquette = 9,
      required this.image});

  @override
  Widget build(BuildContext context) => Transform.rotate(
        angle: angle,
        child: Container(
          width: largeur,
          height: hauteur,
          padding: const EdgeInsets.all(7),
          decoration: relief(Colors.white, 16),
          child: Stack(fit: StackFit.expand, children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: ColoredBox(color: const Color(0xFFF2F1EF), child: image),
            ),
            Positioned(
              left: 4,
              bottom: 4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                    color: encre, borderRadius: BorderRadius.circular(20)),
                child:
                    Text(etiquette, style: sans(tailleEtiquette, 800, citron)),
              ),
            ),
          ]),
        ),
      );
}

/// Étiquette arrondie en relief.
class Etiquette extends StatelessWidget {
  final String texte;
  final Color fond;
  final double taille;
  const Etiquette(this.texte, this.fond, {super.key, this.taille = 12});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: relief(fond, 30),
        child: Text(texte, style: sans(taille, 800)),
      );
}

/// Pastille de filtre, noire quand elle est active.
/// À poser dans une rangée défilante, qu'elle fait glisser pour rester visible.
class Pastille extends StatefulWidget {
  final String texte;
  final bool active;
  final VoidCallback onTap;
  const Pastille(this.texte,
      {super.key, required this.active, required this.onTap});

  @override
  State<Pastille> createState() => _PastilleState();
}

class _PastilleState extends State<Pastille> {
  @override
  void initState() {
    super.initState();
    if (widget.active) _montrer();
  }

  @override
  void didUpdateWidget(Pastille ancienne) {
    super.didUpdateWidget(ancienne);
    if (widget.active && !ancienne.active) _montrer();
  }

  void _montrer() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        // Seulement la rangée, pas la page (contrairement à Scrollable.ensureVisible),
        // et seulement si la pastille est coupée d'un côté ou de l'autre.
        final rangee = Scrollable.of(context, axis: Axis.horizontal).position;
        for (final bord in const [
          ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
          ScrollPositionAlignmentPolicy.keepVisibleAtStart,
        ]) {
          rangee.ensureVisible(context.findRenderObject()!,
              alignmentPolicy: bord,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut);
        }
      });

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: widget.active,
        child: GestureDetector(
          onTap: widget.onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 10),
            decoration: BoxDecoration(
              color: widget.active ? encre : Colors.white,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: encre, width: 2),
            ),
            child: Text(widget.texte,
                style: sans(12, 800, widget.active ? citron : encre)
                    .copyWith(letterSpacing: 0.5)),
          ),
        ),
      );
}

enum Onglet { accueil, gardeRobe, tenues, favoris }

/// Barre de navigation flottante ; l'onglet affiché est sur un rond crème.
class BarreNavigation extends StatelessWidget {
  final Onglet actif;
  final VoidCallback onAccueil, onGardeRobe, onAjouter, onTenues, onFavoris;
  const BarreNavigation(
      {super.key,
      required this.actif,
      required this.onAccueil,
      required this.onGardeRobe,
      required this.onAjouter,
      required this.onTenues,
      required this.onFavoris});

  @override
  Widget build(BuildContext context) {
    Widget bouton(IconData icone, String nom, VoidCallback action,
            {Color? fond, Color couleur = creme, double taille = 48}) =>
        Container(
          width: taille,
          height: taille,
          decoration: BoxDecoration(color: fond, shape: BoxShape.circle),
          child: IconButton(
              tooltip: nom,
              color: couleur,
              icon: Icon(icone),
              onPressed: action),
        );
    Widget onglet(Onglet o, IconData icone, String nom, VoidCallback action) =>
        o == actif
            ? bouton(icone, nom, action, fond: creme, couleur: encre)
            : bouton(icone, nom, action);
    return Container(
      height: 76,
      padding: const EdgeInsets.symmetric(horizontal: 10), // tient à 320 dp
      decoration: relief(encre, 40),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        onglet(Onglet.accueil, Icons.home, 'Accueil', onAccueil),
        onglet(Onglet.gardeRobe, Icons.checkroom, 'Ma garde-robe', onGardeRobe),
        bouton(Icons.camera_alt, 'Ajouter une pièce', onAjouter,
            fond: citron, couleur: encre, taille: 60),
        onglet(Onglet.tenues, Icons.star, 'Tenues', onTenues),
        onglet(Onglet.favoris, Icons.favorite, 'Favoris', onFavoris),
      ]),
    );
  }
}

/// Rond rose avec l'initiale, ou une silhouette sans nom.
class Avatar extends StatelessWidget {
  final String? nom;
  final double taille;
  const Avatar({super.key, required this.nom, required this.taille});

  @override
  Widget build(BuildContext context) => Container(
        width: taille,
        height: taille,
        alignment: Alignment.center,
        decoration: BoxDecoration(
            color: rose,
            shape: BoxShape.circle,
            border: Border.all(color: encre, width: 2)),
        child: nom == null
            ? Icon(Icons.person, size: taille * 0.6, color: encre)
            : MediaQuery.withNoTextScaling(
                child: Text(nom!.characters.first.toUpperCase(),
                    style: syne(taille * 0.42, encre, 700))),
      );
}

/// Style commun des champs de saisie.
InputDecoration champ(String nom) {
  OutlineInputBorder bord(Color c, [double epaisseur = 2]) =>
      OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: c, width: epaisseur));
  const rouge = Color(0xFFB3261E);
  return InputDecoration(
    labelText: nom,
    labelStyle: sans(14, 500),
    errorStyle: sans(12, 700, rouge),
    filled: true,
    fillColor: Colors.white,
    enabledBorder: bord(encre),
    focusedBorder: bord(violet, 3),
    errorBorder: bord(rouge),
    focusedErrorBorder: bord(rouge, 3),
  );
}

/// Bouton sur toute la largeur, avec icône facultative.
class BoutonLarge extends StatelessWidget {
  final String texte;
  final Widget? icone;
  final Color fond, encreTexte;
  final VoidCallback? onTap;
  const BoutonLarge(
      {super.key,
      required this.texte,
      required this.fond,
      required this.onTap,
      this.icone,
      this.encreTexte = encre});

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        enabled: onTap != null,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            decoration: relief(fond, 30),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              if (icone case final icone?) ...[
                icone,
                const SizedBox(width: 10)
              ],
              Flexible(child: Text(texte, style: sans(14, 800, encreTexte))),
            ]),
          ),
        ),
      );
}
