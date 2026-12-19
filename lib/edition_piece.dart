import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:google_mlkit_subject_segmentation/google_mlkit_subject_segmentation.dart';

import 'couleurs.dart';
import 'db.dart';
import 'detection_type.dart';
import 'models/piece.dart';

// Couleurs proposées en plus de celle détectée sur la photo, si la détection se trompe.
const _palette = <Color>[
  Colors.black,
  Colors.white,
  Colors.grey,
  Color(0xFF1E3A5F),
  Colors.blue,
  Colors.red,
  Colors.pink,
  Colors.orange,
  Colors.yellow,
  Colors.green,
  Color(0xFF6B4F2A),
  Color(0xFFD8C3A5),
  Colors.purple,
];

/// Ajout (photo puis formulaire) ou modification d'une pièce existante. Renvoie la pièce enregistrée, ou null.
class EditionPiece extends StatefulWidget {
  final Piece? piece; // null = ajout
  const EditionPiece({super.key, this.piece});

  @override
  State<EditionPiece> createState() => _EditionPieceState();
}

class _EditionPieceState extends State<EditionPiece> {
  CameraController? _camera;
  String? _erreur;
  late String? _photo = widget.piece?.photoPath; // null = mode caméra
  bool _analyse = false; // détourage + couleur en cours
  late bool _detoure = widget.piece != null; // false = afficher l'avertissement
  bool _enregistre = false;
  late bool _typeChoisi =
      widget.piece != null; // choisi à la main : ne plus le deviner
  bool _typeInconnu = false;
  Color? _couleurDetectee;

  late PieceType _type = widget.piece?.type ?? PieceType.haut;
  late Color _couleur = Color(widget.piece?.couleur ?? _palette.first.value);
  late final _saisons = <Saison>{...?widget.piece?.saisons};
  late final _tags = TextEditingController(text: widget.piece?.tags.join(', '));

  @override
  void initState() {
    super.initState();
    if (_photo == null) _ouvrirCamera();
  }

  Future<void> _ouvrirCamera() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw CameraException('none', 'Aucune caméra trouvée');
      }
      final c = CameraController(cameras.first, ResolutionPreset.high,
          enableAudio: false);
      await c.initialize();
      if (!mounted) return c.dispose();
      setState(() => _camera = c);
    } on CameraException catch (e) {
      if (mounted) setState(() => _erreur = e.description ?? e.code);
    }
  }

  Future<void> _prendre() async {
    final photo = await _camera!.takePicture();
    // La photo du plugin est en cache : on la copie dans le dossier de l'app pour qu'elle survive.
    final dossier = Directory(
        p.join((await getApplicationDocumentsDirectory()).path, 'pieces'));
    await dossier.create(recursive: true);
    final chemin =
        p.join(dossier.path, '${DateTime.now().millisecondsSinceEpoch}.jpg');
    await photo.saveTo(chemin);
    File(photo.path).delete().ignore();
    if (!mounted) {
      File(chemin).delete().ignore();
      return;
    }
    setState(() {
      _photo = chemin;
      _analyse = true;
    });
    final png = await _detourer(chemin);
    if (!mounted) {
      File(png ?? chemin).delete().ignore();
      return;
    }
    setState(() => _photo = png ?? chemin);
    final couleur =
        await couleurDominanteFichier(await File(png ?? chemin).readAsBytes());
    final type = _typeChoisi ? null : await detecterType(png ?? chemin);
    if (!mounted) return;
    setState(() {
      if (!_typeChoisi) {
        _type = type ?? PieceType.haut;
        _typeInconnu = type == null;
      }
      _detoure = png != null;
      if (couleur != null) _couleur = _couleurDetectee = couleur;
      _analyse = false;
    });
  }

  /// Détoure avec ML Kit et écrit un PNG transparent à côté de la photo (supprimée ensuite).
  /// Renvoie null si le détourage échoue (modèle pas encore téléchargé, aucun sujet trouvé…) : on garde la photo brute.
  Future<String?> _detourer(String jpg) async {
    final segmenteur = SubjectSegmenter(
      options: SubjectSegmenterOptions(
        enableForegroundBitmap: true,
        enableForegroundConfidenceMask: false,
        enableMultipleSubjects: SubjectResultOptions(
            enableConfidenceMask: false, enableSubjectBitmap: false),
      ),
    );
    try {
      final octets =
          (await segmenteur.processImage(InputImage.fromFilePath(jpg)))
              .foregroundBitmap;
      // Seulement après un succès : fermer après un échec fait planter l'app dans un thread natif de ML Kit.
      segmenteur.close().ignore();
      if (octets == null) return null;
      final png = p.setExtension(jpg, '.png');
      await File(png).writeAsBytes(octets);
      File(jpg).delete().ignore();
      return png;
    } catch (e) {
      debugPrint('Détourage impossible : $e');
      return null;
    }
  }

  /// Supprime la photo affichée, sauf si c'est celle de la pièce en base.
  void _jeterPhoto() {
    if (_photo != null && _photo != widget.piece?.photoPath) {
      File(_photo!).delete().ignore();
    }
  }

  Future<void> _enregistrer() async {
    if (_enregistre) return;
    _enregistre =
        true; // avant l'écriture : dispose() ne doit plus jeter la photo
    final ancienne = widget.piece;
    final piece = Piece(
      id: ancienne?.id,
      ajouteLe: ancienne?.ajouteLe,
      type: _type,
      couleur: _couleur.value,
      saisons: _saisons,
      photoPath: _photo!,
      tags: _tags.text
          .split(',')
          .map((t) => t.trim())
          .where((t) => t.isNotEmpty)
          .toList(),
    );
    try {
      await (ancienne == null ? Db.ajouter(piece) : Db.modifier(piece));
    } catch (e) {
      _enregistre = false;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Enregistrement impossible : $e')));
      }
      return;
    }
    if (ancienne != null && ancienne.photoPath != piece.photoPath) {
      File(ancienne.photoPath).delete().ignore();
    }
    if (mounted) Navigator.pop(context, piece);
  }

  @override
  void dispose() {
    if (!_enregistre) _jeterPhoto();
    _camera?.dispose();
    _tags.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: Text(
                widget.piece == null ? 'Nouvelle pièce' : 'Modifier la pièce')),
        body: _photo != null ? _formulaire() : _apercu(),
      );

  Widget _apercu() {
    if (_erreur != null) {
      return Center(child: Text('Caméra indisponible : $_erreur'));
    }
    if (_camera == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return Stack(alignment: Alignment.bottomCenter, children: [
      Center(child: CameraPreview(_camera!)),
      Padding(
        padding: const EdgeInsets.all(24),
        child: FloatingActionButton.large(
          onPressed: _prendre,
          tooltip: 'Prendre la photo',
          child: const Icon(Icons.camera),
        ),
      ),
    ]);
  }

  Widget _formulaire() =>
      ListView(padding: const EdgeInsets.all(16), children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.file(File(_photo!), height: 240, fit: BoxFit.cover),
        ),
        TextButton.icon(
          onPressed: _analyse
              ? null
              : () {
                  _jeterPhoto();
                  setState(() => _photo = null);
                  if (_camera == null) _ouvrirCamera();
                },
          icon: const Icon(Icons.refresh),
          label: const Text('Reprendre'),
        ),
        if (_analyse)
          const Row(children: [
            CircularProgressIndicator(),
            SizedBox(width: 12),
            Text('Détourage, détection de la couleur et du type…'),
          ])
        else if (!_detoure)
          const Text('Détourage impossible, photo gardée telle quelle. '
              '(Le modèle ML Kit se télécharge au premier usage : réessayez dans un moment.)'),
        DropdownButtonFormField<PieceType>(
          value: _type,
          decoration: InputDecoration(
              labelText: 'Type',
              helperText: _typeInconnu
                  ? 'Type non reconnu : vérifiez ce choix.'
                  : null),
          items: [
            for (final t in PieceType.values)
              DropdownMenuItem(value: t, child: Text(t.name))
          ],
          onChanged: (t) => setState(() {
            _type = t!;
            _typeChoisi = true;
            _typeInconnu = false;
          }),
        ),
        const SizedBox(height: 16),
        Text(_couleurDetectee != null
            ? 'Couleur (la première est détectée sur la photo)'
            : 'Couleur'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          // Comparées par valeur : Colors.blue != Color(0xFF2196F3) (types différents).
          for (final c in {
            if (_couleurDetectee != null) _couleurDetectee!.value,
            if (widget.piece != null) widget.piece!.couleur,
            for (final c in _palette) c.value,
          })
            GestureDetector(
              onTap: () => setState(() => _couleur = Color(c)),
              child: CircleAvatar(
                radius: 18,
                backgroundColor: c == _couleur.value
                    ? Theme.of(context).colorScheme.primary
                    : Colors.black26,
                child: CircleAvatar(radius: 15, backgroundColor: Color(c)),
              ),
            ),
        ]),
        const SizedBox(height: 16),
        const Text('Saisons (aucune = toutes)'),
        Wrap(spacing: 8, children: [
          for (final s in Saison.values)
            FilterChip(
              label: Text(s.name),
              selected: _saisons.contains(s),
              onSelected: (on) =>
                  setState(() => on ? _saisons.add(s) : _saisons.remove(s)),
            ),
        ]),
        TextField(
          controller: _tags,
          decoration: const InputDecoration(
              labelText: 'Tags (séparés par des virgules)'),
        ),
        const SizedBox(height: 24),
        FilledButton(
            onPressed: _analyse ? null : _enregistrer,
            child: const Text('Enregistrer')),
      ]);
}
