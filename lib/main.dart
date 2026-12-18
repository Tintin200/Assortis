import 'dart:io';

import 'package:flutter/material.dart';

import 'db.dart';
import 'ecran_tenues.dart';
import 'edition_piece.dart';
import 'models/piece.dart';

void main() => runApp(const AssortisApp());

class AssortisApp extends StatelessWidget {
  const AssortisApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Assortis',
        theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
        home: const GardeRobe(),
      );
}

class GardeRobe extends StatefulWidget {
  const GardeRobe({super.key});

  @override
  State<GardeRobe> createState() => _GardeRobeState();
}

class _GardeRobeState extends State<GardeRobe> {
  List<Piece> _pieces = [];
  PieceType? _filtre; // null = tout

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    final pieces = await Db.toutes();
    if (mounted) setState(() => _pieces = pieces);
  }

  /// Sans pièce : ajout. Avec : modification.
  Future<void> _editer([Piece? piece]) async {
    final enregistre = await Navigator.push<bool>(
        context, MaterialPageRoute(builder: (_) => EditionPiece(piece: piece)));
    if (enregistre == true) _charger();
  }

  Future<void> _supprimer(Piece p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Supprimer cette pièce ?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('Annuler')),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Supprimer')),
        ],
      ),
    );
    if (ok != true) return;
    await Db.supprimer(p.id!);
    File(p.photoPath).delete().ignore();
    _charger();
  }

  @override
  Widget build(BuildContext context) {
    final visibles =
        _pieces.where((p) => _filtre == null || p.type == _filtre).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Ma garde-robe'), actions: [
        IconButton(
          icon: const Icon(Icons.checkroom),
          tooltip: 'Proposer une tenue',
          onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => EcranTenues(gardeRobe: _pieces))),
        ),
      ]),
      body: Column(children: [
        Wrap(spacing: 8, children: [
          for (final t in [null, ...PieceType.values])
            ChoiceChip(
              label: Text(t?.name ?? 'tout'),
              selected: t == _filtre,
              onSelected: (_) => setState(() => _filtre = t),
            ),
        ]),
        Expanded(
            child: visibles.isEmpty
                ? Center(
                    child: Text(_pieces.isEmpty
                        ? 'Aucune pièce. Ajoutez-en une avec +'
                        : 'Aucune pièce de ce type.'))
                : GridView.builder(
                    padding: const EdgeInsets.all(8),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8),
                    itemCount: visibles.length,
                    itemBuilder: (_, i) {
                      final p = visibles[i];
                      return GestureDetector(
                        onTap: () => _editer(p),
                        onLongPress: () => _supprimer(p),
                        child: Card(
                          clipBehavior: Clip.antiAlias,
                          child: Stack(fit: StackFit.expand, children: [
                            Image.file(File(p.photoPath), fit: BoxFit.cover),
                            Positioned(
                              left: 4,
                              bottom: 4,
                              child: Chip(
                                avatar: CircleAvatar(
                                    backgroundColor: Color(p.couleur)),
                                label: Text(p.type.name),
                                visualDensity: VisualDensity.compact,
                              ),
                            ),
                          ]),
                        ),
                      );
                    },
                  )),
      ]),
      floatingActionButton: FloatingActionButton(
        onPressed: _editer,
        tooltip: 'Ajouter une pièce',
        child: const Icon(Icons.add_a_photo),
      ),
    );
  }
}
