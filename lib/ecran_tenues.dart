import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'db.dart';
import 'models/piece.dart';
import 'tenues.dart';

class EcranTenues extends StatefulWidget {
  final List<Piece> gardeRobe;
  final bool favoris; // ouvrir directement sur les favoris
  const EcranTenues({super.key, required this.gardeRobe, this.favoris = false});

  @override
  State<EcranTenues> createState() => _EcranTenuesState();
}

class _EcranTenuesState extends State<EcranTenues> {
  late Saison? _saison =
      widget.favoris ? null : saisonDe(DateTime.now()); // null = favoris
  late List<List<Piece>> _tenues;
  Set<String> _favoris = {};
  int _i = 0;

  @override
  void initState() {
    super.initState();
    _generer();
    _chargerFavoris().then((_) {
      if (mounted && widget.favoris) setState(_generer);
    });
  }

  Future<void> _chargerFavoris() async {
    final favoris = await Db.favoris();
    if (mounted) setState(() => _favoris = favoris);
  }

  void _generer() {
    final saison = _saison;
    _tenues = saison == null
        ? tenuesFavorites(widget.gardeRobe, _favoris)
        : tenues(widget.gardeRobe, saison);
    _i = 0;
  }

  void _choisir(Saison? s) => setState(() {
        _saison = s;
        _generer();
      });

  Future<void> _basculerFavori(String cle) async {
    _favoris.contains(cle)
        ? await Db.retirerFavori(cle)
        : await Db.ajouterFavori(cle);
    await _chargerFavoris();
  }

  @override
  Widget build(BuildContext context) {
    final cle = _tenues.isEmpty ? null : cleTenue(_tenues[_i]);
    final favori = _favoris.contains(cle);
    return Scaffold(
      appBar: AppBar(title: const Text('Tenues'), actions: [
        if (cle != null)
          IconButton(
            icon: Icon(favori ? Icons.favorite : Icons.favorite_border),
            tooltip: favori ? 'Retirer des favoris' : 'Ajouter aux favoris',
            onPressed: () => _basculerFavori(cle),
          ),
      ]),
      body: Column(children: [
        Wrap(spacing: 8, children: [
          for (final s in Saison.values)
            ChoiceChip(
              label: Text(s.name),
              selected: s == _saison,
              onSelected: (_) => _choisir(s),
            ),
          ChoiceChip(
            label: const Text('favoris'),
            selected: _saison == null,
            onSelected: (_) => _choisir(null),
          ),
        ]),
        Expanded(
          child: _tenues.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(_saison == null
                        ? 'Aucune tenue favorite. Ajoutez-en avec le cœur.'
                        : 'Aucune tenue possible pour cette saison.\n'
                            'Il faut au moins un haut et un bas (ou une robe) '
                            'dont les couleurs s\'accordent.'),
                  ),
                )
              : ListView(padding: const EdgeInsets.all(16), children: [
                  for (final p in _tenues[_i])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Image.file(File(p.photoPath), height: 160),
                    ),
                ]),
        ),
        if (_tenues.length > 1)
          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton.icon(
              onPressed: () => setState(() => _i = (_i + 1) % _tenues.length),
              icon: const Icon(Icons.shuffle),
              label: Text('Autre tenue (${_i + 1}/${_tenues.length})'),
            ),
          ),
      ]),
    );
  }
}
