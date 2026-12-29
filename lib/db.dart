import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'models/piece.dart';

// Une tenue favorite = les ids de ses pièces, triés et séparés par des virgules (voir cleTenue).
const _createFavoris = 'CREATE TABLE favoris (piece_ids TEXT PRIMARY KEY)';

typedef Donnees = (List<Piece> pieces, Set<String> favoris);

class Db {
  static Future<Donnees> donnees() async => (await toutes(), await favoris());

  static Database? _db;

  static Future<Database> get _instance async => _db ??= await openDatabase(
        join(await getDatabasesPath(), 'assortis.db'),
        version: 2,
        onCreate: (db, _) async {
          await db.execute(Piece.createTable);
          await db.execute(_createFavoris);
        },
        onUpgrade: (db, ancienne, _) async {
          if (ancienne < 2) await db.execute(_createFavoris);
        },
      );

  static Future<int> ajouter(Piece p) async =>
      (await _instance).insert('pieces', p.toMap());

  static Future<void> modifier(Piece p) async => (await _instance)
      .update('pieces', p.toMap(), where: 'id = ?', whereArgs: [p.id]);

  static Future<List<Piece>> toutes() async =>
      (await (await _instance).query('pieces', orderBy: 'ajoute_le DESC'))
          .map(Piece.fromMap)
          .toList();

  /// Supprime la pièce et les tenues favorites qui la contiennent.
  static Future<void> supprimer(int id) async =>
      (await _instance).transaction((t) async {
        await t.delete('favoris',
            where: "',' || piece_ids || ',' LIKE ?", whereArgs: ['%,$id,%']);
        await t.delete('pieces', where: 'id = ?', whereArgs: [id]);
      });

  static Future<Set<String>> favoris() async => {
        for (final l in await (await _instance).query('favoris'))
          l['piece_ids'] as String
      };

  static Future<void> ajouterFavori(String cle) async =>
      (await _instance).insert('favoris', {'piece_ids': cle},
          conflictAlgorithm: ConflictAlgorithm.ignore);

  static Future<void> retirerFavori(String cle) async => (await _instance)
      .delete('favoris', where: 'piece_ids = ?', whereArgs: [cle]);
}
