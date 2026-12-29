// Couleurs et polices de la maquette Figma.
import 'package:material_ui/material_ui.dart';

const creme = Color(0xFFF3EEE4);
const encre = Color(0xFF121014);
const citron = Color(0xFFD4FF3F);
const violet = Color(0xFF5B3BFF);
const rose = Color(0xFFFF8FD0);
const ciel = Color(0xFFA3D4FF);

// Polices variables : le poids passe par l'axe "wght", fontWeight seul ne suffit pas.
TextStyle _police(String famille, double taille, int graisse, Color couleur) =>
    TextStyle(
        fontFamily: famille,
        fontSize: taille,
        color: couleur,
        height: 1.15,
        fontVariations: [FontVariation('wght', graisse.toDouble())]);
TextStyle syne(double taille, [Color c = encre, int graisse = 800]) =>
    _police('Syne', taille, graisse, c);
TextStyle sans(double taille, [int graisse = 700, Color c = encre]) =>
    _police('DMSans', taille, graisse, c);
TextStyle serif(double taille, [Color c = encre]) => TextStyle(
    fontFamily: 'InstrumentSerif',
    fontStyle: FontStyle.italic,
    fontSize: taille,
    height: 1,
    color: c);

/// Bordure encre et ombre pleine décalée, la signature de la maquette.
BoxDecoration relief(Color fond, double rayon) => BoxDecoration(
      color: fond,
      borderRadius: BorderRadius.circular(rayon),
      border: Border.all(color: encre, width: 2),
      boxShadow: const [BoxShadow(color: encre, offset: Offset(3, 4))],
    );
