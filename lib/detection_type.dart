import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';

import 'models/piece.dart';

// Étiquettes du modèle ML Kit de base. Il ne connaît ni « t-shirt » ni « pantalon ».
const _types = {
  'Jersey': PieceType.haut,
  'Polo': PieceType.haut,
  'Jeans': PieceType.bas,
  'Shorts': PieceType.bas,
  'Leggings': PieceType.bas,
  'Tights': PieceType.bas,
  'Dress': PieceType.robe,
  'Gown': PieceType.robe,
  'Sari': PieceType.robe,
  'Jacket': PieceType.veste,
  'Blazer': PieceType.veste,
  'Outerwear': PieceType.veste,
  'Tuxedo': PieceType.veste,
  'Shoe': PieceType.chaussures,
  'Sneakers': PieceType.chaussures,
  'Hat': PieceType.accessoire,
  'Cap': PieceType.accessoire,
  'Beanie': PieceType.accessoire,
  'Scarf': PieceType.accessoire,
  'Handbag': PieceType.accessoire,
  'Bag': PieceType.accessoire,
  'Sunglasses': PieceType.accessoire,
  'Glasses': PieceType.accessoire,
  'Necklace': PieceType.accessoire,
  'Bracelet': PieceType.accessoire,
  'Bangle': PieceType.accessoire,
  'Ring': PieceType.accessoire,
  'Jewellery': PieceType.accessoire,
};

/// Type de l'étiquette de vêtement la plus sûre, ou null si aucune n'atteint 60 %.
/// Seuil réglé sur 3 vraies pièces : un haut y sortait « Jacket » à 53 %.
PieceType? typeDepuisEtiquettes(Map<String, double> etiquettes) {
  PieceType? meilleur;
  var score = 0.6;
  etiquettes.forEach((nom, confiance) {
    final type = _types[nom];
    if (type != null && confiance >= score) {
      meilleur = type;
      score = confiance;
    }
  });
  return meilleur;
}

/// Devine le type d'une pièce d'après sa photo, en local. null = non reconnu.
Future<PieceType?> detecterType(String photo) async {
  final blanc = File('$photo.blanc.png');
  try {
    await blanc.writeAsBytes(await _surFondBlanc(photo));
    final etiqueteur = ImageLabeler(options: ImageLabelerOptions());
    final resultat =
        await etiqueteur.processImage(InputImage.fromFilePath(blanc.path));
    etiqueteur.close().ignore();
    return typeDepuisEtiquettes(
        {for (final e in resultat) e.label: e.confidence});
  } catch (e) {
    debugPrint('Détection du type impossible : $e');
    return null;
  } finally {
    blanc.delete().ignore();
  }
}

/// La transparence du détourage perturbe ML Kit : sur fond blanc, il est nettement plus sûr.
Future<Uint8List> _surFondBlanc(String photo) async {
  final codec = await instantiateImageCodec(await File(photo).readAsBytes());
  final image = (await codec.getNextFrame()).image;
  final dessin = PictureRecorder();
  Canvas(dessin)
    ..drawColor(const Color(0xFFFFFFFF), BlendMode.src)
    ..drawImage(image, Offset.zero, Paint());
  final plat = await dessin.endRecording().toImage(image.width, image.height);
  final octets = await plat.toByteData(format: ImageByteFormat.png);
  image.dispose();
  plat.dispose();
  return octets!.buffer.asUint8List();
}
