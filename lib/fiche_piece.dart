import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'db.dart';
import 'edition_piece.dart';
import 'models/piece.dart';

/// Demande confirmation puis supprime la pièce et sa photo. Renvoie true si supprimée.
Future<bool> supprimerPiece(BuildContext context, Piece piece) async {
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
  if (ok != true) return false;
  await Db.supprimer(piece.id!);
  File(piece.photoPath).delete().ignore();
  return true;
}

/// Photo zoomable et caractéristiques d'une pièce.
class FichePiece extends StatefulWidget {
  final Piece piece;
  const FichePiece({super.key, required this.piece});

  @override
  State<FichePiece> createState() => _FichePieceState();
}

class _FichePieceState extends State<FichePiece> {
  late Piece _piece = widget.piece;

  Future<void> _modifier() async {
    final modifiee = await Navigator.push<Piece>(context,
        MaterialPageRoute(builder: (_) => EditionPiece(piece: _piece)));
    if (modifiee != null && mounted) setState(() => _piece = modifiee);
  }

  Future<void> _supprimer() async {
    if (await supprimerPiece(context, _piece) && mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _piece.ajouteLe;
    String deux(int n) => n.toString().padLeft(2, '0');
    return Scaffold(
      appBar: AppBar(title: Text(_piece.type.name), actions: [
        IconButton(
            icon: const Icon(Icons.edit),
            tooltip: 'Modifier',
            onPressed: _modifier),
        IconButton(
            icon: const Icon(Icons.delete),
            tooltip: 'Supprimer',
            onPressed: _supprimer),
      ]),
      body: Column(children: [
        Expanded(
          flex: 2,
          child: InteractiveViewer(
            key: ValueKey(_piece.photoPath), // nouvelle photo = zoom remis à 1
            maxScale: 6,
            child: SizedBox.expand(
              child: Image.file(File(_piece.photoPath), fit: BoxFit.contain),
            ),
          ),
        ),
        Expanded(
          child: ListView(children: [
            ListTile(
              visualDensity: VisualDensity.compact,
              title: const Text('Couleur'),
              trailing: CircleAvatar(
                radius: 16,
                backgroundColor: Colors.black26,
                child: CircleAvatar(
                    radius: 14, backgroundColor: Color(_piece.couleur)),
              ),
            ),
            ListTile(
              visualDensity: VisualDensity.compact,
              title: const Text('Saisons'),
              subtitle: Text(_piece.saisons.isEmpty
                  ? 'toutes'
                  : _piece.saisons.map((s) => s.name).join(', ')),
            ),
            ListTile(
              visualDensity: VisualDensity.compact,
              title: const Text('Tags'),
              subtitle:
                  Text(_piece.tags.isEmpty ? 'aucun' : _piece.tags.join(', ')),
            ),
            ListTile(
              visualDensity: VisualDensity.compact,
              title: const Text('Ajoutée le'),
              subtitle: Text('${deux(d.day)}/${deux(d.month)}/${d.year}'),
            ),
          ]),
        ),
      ]),
    );
  }
}
