import 'dart:io';

import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_subject_segmentation/google_mlkit_subject_segmentation.dart';

import 'couleurs.dart';
import 'db.dart';
import 'detection_type.dart';
import 'models/piece.dart';
import 'vue_camera.dart';
import 'vue_details.dart';

// Couleurs proposées en plus de celle détectée sur la photo, si la détection se trompe.
const _palette = <Color>[
  // Celles de la maquette d'abord, puis les autres teintes courantes.
  Color(0xFF121014), // noir
  Colors.white,
  Color(0xFF9E9E9E), // gris
  Color(0xFF1E2A47), // marine
  Color(0xFF9AD8FF), // bleu ciel
  Color(0xFFC4532F), // terracotta
  Color(0xFF5B3BFF), // violet
  Colors.blue,
  Colors.red,
  Colors.pink,
  Colors.orange,
  Colors.yellow,
  Colors.green,
  Color(0xFF6B4F2A), // marron
  Color(0xFFD8C3A5), // beige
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
  late bool _valide =
      widget.piece != null; // résultat accepté : on passe au formulaire
  bool _capture = false; // évite deux prises en même temps
  bool _flash = false;
  String? _derniere; // photo de la dernière pièce, pour le bouton galerie

  late PieceType _type = widget.piece?.type ?? PieceType.haut;
  late Color _couleur = Color(widget.piece?.couleur ?? _palette.first.value);
  late final _saisons = <Saison>{...?widget.piece?.saisons};
  late final _tags = TextEditingController(text: widget.piece?.tags.join(', '));

  @override
  void initState() {
    super.initState();
    if (_photo == null) _ouvrirCamera();
    _chargerVignette();
  }

  Future<void> _chargerVignette() async {
    try {
      final pieces = await Db.toutes();
      if (mounted && pieces.isNotEmpty) {
        setState(() => _derniere = pieces.first.photoPath);
      }
    } catch (e) {
      debugPrint('Vignette indisponible : $e'); // l'icône galerie reste
    }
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
      // Le plugin démarre en flash automatique.
      await c.setFlashMode(FlashMode.off).catchError((_) {});
      if (!mounted) return c.dispose();
      setState(() => _camera = c);
    } on CameraException catch (e) {
      if (mounted) setState(() => _erreur = e.description ?? e.code);
    }
  }

  Future<void> _prendre() => _recevoir(() => _camera!.takePicture());

  Future<void> _galerie() => _recevoir(() => ImagePicker()
      .pickImage(source: ImageSource.gallery, maxWidth: 1600, maxHeight: 1600));

  Future<void> _recevoir(Future<XFile?> Function() source) async {
    if (_capture) return;
    _capture = true;
    try {
      final photo = await source();
      if (photo != null && mounted) await _analyser(photo);
    } catch (e) {
      debugPrint('Photo impossible : $e');
      if (mounted) {
        setState(() => _analyse = false);
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Impossible de lire la photo.')));
      }
    } finally {
      _capture = false;
    }
  }

  Future<void> _basculerFlash() async {
    try {
      await _camera!.setFlashMode(_flash ? FlashMode.off : FlashMode.always);
      if (mounted) setState(() => _flash = !_flash);
    } on CameraException catch (e) {
      debugPrint('Flash indisponible : ${e.code}');
    }
  }

  void _reprendre() {
    _jeterPhoto();
    setState(() {
      _photo = null;
      _valide = false;
    });
    if (_camera == null) _ouvrirCamera();
  }

  Future<void> _analyser(XFile photo) async {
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
      _valide = false;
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
  Widget build(BuildContext context) {
    final titre = widget.piece == null ? 'Nouvelle pièce' : 'Modifier la pièce';
    if (_photo != null && _valide) {
      // Pour une nouvelle pièce, « retour » revient à l'étape 1 sans rien perdre.
      return PopScope(
        canPop: widget.piece != null,
        onPopInvokedWithResult: (sorti, _) {
          if (!sorti) setState(() => _valide = false);
        },
        child: _details(),
      );
    }
    return VueCamera(
      titre: titre,
      etape: _photo == null
          ? EtapeCamera.visee
          : _analyse
              ? EtapeCamera.analyse
              : EtapeCamera.resultat,
      apercu: _apercu(),
      vignette: _derniere == null
          ? null
          : Image.file(File(_derniere!), fit: BoxFit.cover),
      type: _type,
      couleur: _couleur,
      detoure: _detoure,
      flash: _flash,
      onFermer: () => Navigator.maybePop(context),
      onDeclencher: _camera == null ? null : _prendre,
      onGalerie: _galerie,
      onFlash: _camera == null ? null : _basculerFlash,
      onReprendre: _reprendre,
      onContinuer: () => setState(() => _valide = true),
    );
  }

  Widget _apercu() {
    if (_photo != null) {
      return Padding(
        padding: const EdgeInsets.all(12),
        child: Image.file(File(_photo!), fit: BoxFit.contain),
      );
    }
    if (_erreur != null) {
      return Center(
          child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
            'Caméra indisponible : $_erreur\nImporte depuis la galerie.',
            textAlign: TextAlign.center),
      ));
    }
    final taille = _camera?.value.previewSize;
    if (taille == null) return const Center(child: CircularProgressIndicator());
    // Remplit le cadre sans déformer ; l'aperçu est en paysage, l'écran en portrait.
    return FittedBox(
      fit: BoxFit.cover,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(
          width: taille.height,
          height: taille.width,
          child: CameraPreview(_camera!)),
    );
  }

  Widget _details() => VueDetails(
        etape: widget.piece == null ? 'ÉTAPE 2/2' : 'MODIFICATION',
        labelBouton:
            widget.piece == null ? 'AJOUTER AU DRESSING' : 'ENREGISTRER',
        photo: Padding(
          padding: const EdgeInsets.all(6),
          child: Image.file(File(_photo!), fit: BoxFit.contain),
        ),
        type: _type,
        typeInconnu: _typeInconnu,
        couleur: _couleur,
        // Comparées par valeur : Colors.blue != Color(0xFF2196F3) (types différents).
        couleurs: [
          for (final valeur in {
            if (_couleurDetectee != null) _couleurDetectee!.value,
            if (widget.piece != null) widget.piece!.couleur,
            for (final c in _palette) c.value,
          })
            Color(valeur)
        ],
        saisons: _saisons,
        tags: _tags,
        onRetour: () => Navigator.maybePop(context),
        onReprendre: widget.piece == null ? null : _reprendre,
        onType: (t) => setState(() {
          _type = t;
          _typeChoisi = true;
          _typeInconnu = false;
        }),
        onSaison: (s) => setState(
            () => _saisons.contains(s) ? _saisons.remove(s) : _saisons.add(s)),
        onCouleur: (c) => setState(() => _couleur = c),
        onEnregistrer: _enregistrer,
      );
}
