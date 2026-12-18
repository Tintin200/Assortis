import 'dart:io';

import 'package:assortis/db.dart';
import 'package:assortis/models/piece.dart';
import 'package:assortis/tenues.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Piece piece(PieceType t, {int? id}) =>
    Piece(id: id, type: t, couleur: 0xFF000000, photoPath: 'x');

void main() {
  test('migration v1 → v2, modification, favoris, suppression', () async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    final dossier = await Directory.systemTemp.createTemp('assortis');
    await databaseFactory.setDatabasesPath(dossier.path);

    // Base telle que créée par la première version de l'app.
    final v1 = await openDatabase(join(dossier.path, 'assortis.db'),
        version: 1, onCreate: (db, _) => db.execute(Piece.createTable));
    for (var i = 0; i < 12; i++) {
      await v1.insert('pieces', piece(PieceType.haut).toMap());
    }
    await v1.close();

    expect((await Db.toutes()).length, 12);

    await Db.modifier(piece(PieceType.bas, id: 12));
    final pieces = await Db.toutes();
    expect(pieces.length, 12);
    Piece parId(int id) => pieces.firstWhere((p) => p.id == id);
    expect(parId(12).type, PieceType.bas);

    final cle = cleTenue([parId(12), parId(2)]);
    expect(cle, '2,12');
    await Db.ajouterFavori(cle);
    await Db.ajouterFavori(cle); // doublon ignoré
    await Db.ajouterFavori('3,4');
    expect(await Db.favoris(), {'2,12', '3,4'});
    expect(tenuesFavorites(pieces, {cle}).single.map((p) => p.id), [2, 12]);

    await Db.supprimer(1); // ne doit pas toucher 12
    expect(await Db.favoris(), {'2,12', '3,4'});
    await Db.supprimer(12);
    expect(await Db.favoris(), {'3,4'});
    await Db.retirerFavori('3,4');
    expect(await Db.favoris(), isEmpty);
    expect((await Db.toutes()).length, 10);
  });
}
