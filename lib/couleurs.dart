import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/painting.dart';

/// Neutre = va avec tout : peu saturé (blanc, gris, beige) ou sombre (noir, marine, marron).
bool estNeutre(Color c) {
  final hsv = HSVColor.fromColor(c);
  return hsv.saturation < 0.25 || hsv.value < 0.45;
}

/// Deux couleurs vives s'accordent si elles sont proches (camaïeu/analogues)
/// ou opposées (complémentaires) sur le cercle chromatique.
bool sAccordent(Color a, Color b) {
  if (estNeutre(a) || estNeutre(b)) return true;
  final d = (HSVColor.fromColor(a).hue - HSVColor.fromColor(b).hue).abs() % 360;
  final ecart = d > 180 ? 360 - d : d;
  return ecart <= 40 || ecart >= 160;
}

/// Couleur la plus fréquente des pixels opaques d'une image RGBA.
/// Les couleurs sont regroupées par paquets (3 bits par canal) pour que les nuances d'un même tissu comptent ensemble.
Color? couleurDominante(Uint8List rgba) {
  final compte = <int, int>{};
  final sommes = <int, List<int>>{};
  for (var i = 0; i + 3 < rgba.length; i += 4) {
    if (rgba[i + 3] < 128) continue; // fond détouré
    final r = rgba[i], g = rgba[i + 1], b = rgba[i + 2];
    final cle = (r >> 5) << 6 | (g >> 5) << 3 | (b >> 5);
    compte[cle] = (compte[cle] ?? 0) + 1;
    final s = sommes.putIfAbsent(cle, () => [0, 0, 0]);
    s[0] += r;
    s[1] += g;
    s[2] += b;
  }
  if (compte.isEmpty) return null;
  final meilleur = compte.entries.reduce((a, b) => a.value >= b.value ? a : b);
  final s = sommes[meilleur.key]!, n = meilleur.value;
  return Color.fromARGB(255, s[0] ~/ n, s[1] ~/ n, s[2] ~/ n);
}

/// Décode une image (PNG/JPEG) en petit format puis en extrait la couleur dominante.
Future<Color?> couleurDominanteFichier(Uint8List octets) async {
  final codec = await instantiateImageCodec(octets, targetWidth: 100);
  final image = (await codec.getNextFrame()).image;
  final data = await image.toByteData(format: ImageByteFormat.rawRgba);
  image.dispose();
  return data == null ? null : couleurDominante(data.buffer.asUint8List());
}
