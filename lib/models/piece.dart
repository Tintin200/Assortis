import 'dart:convert';

enum PieceType { haut, bas, robe, veste, chaussures, accessoire }

enum Saison { printemps, ete, automne, hiver }

/// Une pièce de la garde-robe.
class Piece {
  final int? id; // null tant que pas en base
  final PieceType type;
  final int
      couleur; // ARGB (Color.value) : le moteur de règles en tire teinte/saturation
  final Set<Saison> saisons; // vide = toutes saisons
  final String photoPath; // PNG détouré dans le dossier de l'app, pas en BLOB
  final List<String> tags;
  final DateTime ajouteLe;

  Piece({
    this.id,
    required this.type,
    required this.couleur,
    this.saisons = const {},
    required this.photoPath,
    this.tags = const [],
    DateTime? ajouteLe,
  }) : ajouteLe = ajouteLe ?? DateTime.now();

  static const createTable = '''
    CREATE TABLE pieces (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      type TEXT NOT NULL,
      couleur INTEGER NOT NULL,
      saisons TEXT NOT NULL,
      photo_path TEXT NOT NULL,
      tags TEXT NOT NULL,
      ajoute_le INTEGER NOT NULL
    )''';

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'type': type.name,
        'couleur': couleur,
        'saisons': saisons.map((s) => s.name).join(','),
        'photo_path': photoPath,
        'tags': jsonEncode(tags),
        'ajoute_le': ajouteLe.millisecondsSinceEpoch,
      };

  factory Piece.fromMap(Map<String, Object?> m) {
    final saisons = m['saisons'] as String;
    return Piece(
      id: m['id'] as int?,
      type: PieceType.values.byName(m['type'] as String),
      couleur: m['couleur'] as int,
      saisons: saisons.isEmpty
          ? {}
          : saisons.split(',').map(Saison.values.byName).toSet(),
      photoPath: m['photo_path'] as String,
      tags: List<String>.from(jsonDecode(m['tags'] as String)),
      ajouteLe: DateTime.fromMillisecondsSinceEpoch(m['ajoute_le'] as int),
    );
  }

  bool portableEn(Saison s) => saisons.isEmpty || saisons.contains(s);
}
