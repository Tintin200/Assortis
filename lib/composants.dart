// Éléments de la maquette communs à plusieurs écrans.
import 'package:material_ui/material_ui.dart';

import 'style.dart';

/// Photo encadrée de blanc, penchée, avec son étiquette noire.
class PhotoEncadree extends StatelessWidget {
  final double angle, largeur, hauteur;
  final String etiquette;
  final Widget image;
  const PhotoEncadree(
      {super.key,
      required this.angle,
      this.largeur = 104,
      this.hauteur = 124,
      required this.etiquette,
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
                child: Text(etiquette, style: sans(9, 800, citron)),
              ),
            ),
          ]),
        ),
      );
}

enum Onglet { accueil, gardeRobe }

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
        bouton(Icons.star, 'Tenues', onTenues),
        bouton(Icons.favorite, 'Favoris', onFavoris),
      ]),
    );
  }
}
