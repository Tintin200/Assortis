import 'dart:math';
import 'dart:ui';

import 'couleurs.dart';
import 'models/piece.dart';

/// Saison météo (hémisphère nord).
Saison saisonDe(DateTime d) => switch (d.month) {
      3 || 4 || 5 => Saison.printemps,
      6 || 7 || 8 => Saison.ete,
      9 || 10 || 11 => Saison.automne,
      _ => Saison.hiver,
    };

/// Toutes les tenues valides pour la saison, mélangées.
/// Tenue = (haut + bas) ou robe, + chaussures si on en a, + veste selon la saison,
/// + un accessoire au hasard parmi ceux qui s'accordent.
// shortcut: produit cartésien complet, ok pour quelques centaines de pièces ; passer à un tirage aléatoire au-delà.
List<List<Piece>> tenues(List<Piece> gardeRobe, Saison saison,
    {Random? random}) {
  final hasard = random ?? Random();
  final dispo = gardeRobe.where((p) => p.portableEn(saison));
  List<Piece> de(PieceType t) => dispo.where((p) => p.type == t).toList();

  final hauts = de(PieceType.haut), bas = de(PieceType.bas);
  final bases = <List<Piece>>[
    for (final h in hauts)
      for (final b in bas) [h, b],
    for (final r in de(PieceType.robe)) [r],
  ];

  final chaussures = de(PieceType.chaussures);
  final optChaussures = chaussures.isEmpty ? <Piece?>[null] : chaussures;

  final vestes = de(PieceType.veste);
  final optVestes = switch (saison) {
    Saison.ete => <Piece?>[null],
    Saison.printemps => <Piece?>[null, ...vestes],
    _ => vestes.isEmpty
        ? <Piece?>[null]
        : vestes, // froid : veste obligatoire si on en a
  };

  final accessoires = de(PieceType.accessoire);

  final resultat = <List<Piece>>[];
  for (final base in bases) {
    for (final c in optChaussures) {
      for (final v in optVestes) {
        final tenue = [if (v != null) v, ...base, if (c != null) c];
        if (!_couleursOk(tenue)) continue;
        // Un seul accessoire par tenue, pour ne pas multiplier les combinaisons.
        final possibles =
            accessoires.where((a) => _couleursOk([...tenue, a])).toList();
        resultat.add([
          ...tenue,
          if (possibles.isNotEmpty) possibles[hasard.nextInt(possibles.length)],
        ]);
      }
    }
  }
  return resultat..shuffle(hasard);
}

String nomSaison(Saison s) => s == Saison.ete ? 'été' : s.name;

bool estClassique(List<Piece> tenue) =>
    tenue.every((p) => estNeutre(Color(p.couleur)));

/// « Classique d’hiver », ou juste « Classique » sans saison.
String titreTenue(List<Piece> tenue, Saison? saison,
        {String separateur = ' '}) =>
    [
      estClassique(tenue) ? 'Classique' : 'Éclat',
      if (saison != null)
        '${saison == Saison.printemps ? 'de ' : 'd’'}${nomSaison(saison)}',
    ].join(separateur);

/// Noms des couleurs de la tenue, sans doublon.
List<String> couleursTenue(List<Piece> tenue) =>
    {for (final p in tenue) nomCouleur(Color(p.couleur))}.toList();

/// Identifie une tenue par ses pièces, quel que soit leur ordre.
String cleTenue(List<Piece> tenue) =>
    (tenue.map((p) => p.id!).toList()..sort()).join(',');

/// Retrouve les pièces des tenues favorites, toutes saisons confondues.
List<List<Piece>> tenuesFavorites(List<Piece> gardeRobe, Set<String> cles) {
  final parId = {for (final p in gardeRobe) p.id: p};
  return [
    for (final cle in cles)
      [for (final id in cle.split(',')) parId[int.parse(id)]!]
        ..sort((a, b) => a.type.index - b.type.index)
  ];
}

bool _couleursOk(List<Piece> tenue) {
  for (var i = 0; i < tenue.length; i++) {
    for (var j = i + 1; j < tenue.length; j++) {
      if (!sAccordent(Color(tenue[i].couleur), Color(tenue[j].couleur))) {
        return false;
      }
    }
  }
  return true;
}
