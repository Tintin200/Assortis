import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'db.dart';
import 'ecran_tenues.dart';
import 'edition_piece.dart';
import 'fiche_piece.dart';
import 'models/piece.dart';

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

  Future<void> _ajouter() async {
    final ajoutee = await Navigator.push<Piece>(
        context, MaterialPageRoute(builder: (_) => const EditionPiece()));
    if (ajoutee != null) _charger();
  }

  Future<void> _ouvrir(Piece p) async {
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => FichePiece(piece: p)));
    _charger(); // la pièce a pu être modifiée ou supprimée
  }

  Future<void> _supprimer(Piece p) async {
    if (await supprimerPiece(context, p)) _charger();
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
                        onTap: () => _ouvrir(p),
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
        onPressed: _ajouter,
        tooltip: 'Ajouter une pièce',
        child: const Icon(Icons.add_a_photo),
      ),
    );
  }
}
