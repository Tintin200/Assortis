import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'couleurs.dart';
import 'models/piece.dart';
import 'style.dart';

enum EtapeCamera { visee, analyse, resultat }

/// Écran sombre « Nouvelle pièce » de la maquette. L'affichage seul : la caméra
/// et l'analyse sont pilotées par EditionPiece.
class VueCamera extends StatelessWidget {
  final String titre;
  final EtapeCamera etape;
  final Widget apercu;
  final Widget? vignette; // dernière pièce, sur le bouton galerie
  final PieceType type;
  final Color couleur;
  final bool detoure;
  final bool flash;
  final VoidCallback onFermer;
  final VoidCallback? onDeclencher; // null tant que la caméra n'est pas prête
  final VoidCallback onGalerie;
  final VoidCallback? onFlash;
  final VoidCallback onReprendre;
  final VoidCallback onContinuer;

  const VueCamera({
    super.key,
    required this.titre,
    required this.etape,
    required this.apercu,
    this.vignette,
    required this.type,
    required this.couleur,
    required this.detoure,
    required this.flash,
    required this.onFermer,
    required this.onDeclencher,
    required this.onGalerie,
    required this.onFlash,
    required this.onReprendre,
    required this.onContinuer,
  });

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Scaffold(
          backgroundColor: encre,
          body: SafeArea(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
                child: Row(children: [
                  _rond(Icons.close, 'Fermer', onFermer),
                  const SizedBox(width: 16),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(titre, style: syne(20, creme)),
                    ),
                  ),
                ]),
              ),
              Expanded(child: _cadre(context)),
              const SizedBox(height: 40),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  switch (etape) {
                    EtapeCamera.visee => 'Pose-le à plat, sur un fond uni.',
                    EtapeCamera.analyse => 'Un instant, je regarde ça…',
                    EtapeCamera.resultat => detoure
                        ? 'C’est bien ça ?'
                        : 'Détourage impossible, photo gardée telle quelle.',
                  },
                  textAlign: TextAlign.center,
                  style: serif(20, creme).copyWith(height: 1.15),
                ),
              ),
              const SizedBox(height: 24),
              _commandes(),
              const SizedBox(height: 32),
            ]),
          ),
        ),
      );

  Widget _cadre(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Stack(clipBehavior: Clip.none, fit: StackFit.expand, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: ColoredBox(color: const Color(0xFFF2F1EF), child: apercu),
          ),
          if (etape != EtapeCamera.resultat)
            IgnorePointer(
              child: _Visee(anime: etape == EtapeCamera.analyse),
            ),
          if (etape == EtapeCamera.resultat)
            Positioned(left: 16, right: 16, bottom: -22, child: _fiche()),
        ]),
      );

  /// Ce que l'analyse a trouvé : « Haut · crème ».
  Widget _fiche() {
    final nom = '${type.name[0].toUpperCase()}${type.name.substring(1)}';
    return Align(
      alignment: Alignment.centerLeft,
      child: Transform.rotate(
        angle: 0.035,
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 10, 16, 10),
          decoration: relief(Colors.white, 16),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                  color: couleur,
                  shape: BoxShape.circle,
                  border: Border.all(color: encre, width: 2)),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('$nom · ${nomCouleur(couleur)}', style: syne(18)),
                    Text(detoure ? 'FOND DÉTOURÉ ✓' : 'FOND GARDÉ',
                        style: sans(10, 700, encre.withOpacity(0.55))),
                  ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _commandes() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 36),
        child:
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          if (etape == EtapeCamera.visee)
            _galerie()
          else if (etape == EtapeCamera.resultat)
            _rond(Icons.refresh, 'Reprendre', onReprendre)
          else
            const SizedBox(width: 52),
          _declencheur(),
          if (etape == EtapeCamera.visee)
            _rond(Icons.bolt, flash ? 'Couper le flash' : 'Activer le flash',
                onFlash,
                fond: flash ? citron : Colors.white)
          else
            const SizedBox(width: 52),
        ]),
      );

  Widget _declencheur() {
    final suite = etape == EtapeCamera.resultat;
    final action = switch (etape) {
      EtapeCamera.visee => onDeclencher,
      EtapeCamera.analyse => null,
      EtapeCamera.resultat => onContinuer,
    };
    return Semantics(
      button: true,
      enabled: action != null,
      label: suite ? 'Continuer' : 'Prendre la photo',
      child: GestureDetector(
        onTap: action,
        child: Container(
          width: 108,
          height: 108,
          padding: const EdgeInsets.all(9),
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: creme, width: 3)),
          child: DecoratedBox(
            decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: action == null ? citron.withOpacity(0.35) : citron),
            child:
                suite ? const Icon(Icons.check, size: 40, color: encre) : null,
          ),
        ),
      ),
    );
  }

  Widget _galerie() => Semantics(
        button: true,
        label: 'Importer depuis la galerie',
        child: GestureDetector(
          onTap: onGalerie,
          child: Transform.rotate(
            angle: -0.14,
            child: Container(
              width: 52,
              height: 52,
              padding: const EdgeInsets.all(5),
              decoration: relief(Colors.white, 14),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child:
                    vignette ?? const Icon(Icons.photo_library, color: encre),
              ),
            ),
          ),
        ),
      );

  Widget _rond(IconData icone, String nom, VoidCallback? action,
          {Color fond = Colors.white}) =>
      Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(color: fond, shape: BoxShape.circle),
        child: IconButton(
            tooltip: nom, color: encre, icon: Icon(icone), onPressed: action),
      );
}

/// Coins de visée et ligne de balayage, qui bouge pendant l'analyse.
class _Visee extends StatefulWidget {
  final bool anime;
  const _Visee({required this.anime});

  @override
  State<_Visee> createState() => _ViseeState();
}

class _ViseeState extends State<_Visee> with SingleTickerProviderStateMixin {
  late final _anim = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1200), value: 0.5);

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bouge = widget.anime && !MediaQuery.disableAnimationsOf(context);
    if (!bouge) {
      _anim.value = 0.5;
    } else if (!_anim.isAnimating) {
      _anim.repeat(reverse: true);
    }
    return CustomPaint(painter: _PeintreVisee(_anim));
  }
}

class _PeintreVisee extends CustomPainter {
  final Animation<double> ligne;
  _PeintreVisee(this.ligne) : super(repaint: ligne);

  @override
  void paint(Canvas canvas, Size size) {
    final zone = (Offset.zero & size).deflate(34);
    final trait = Paint()
      ..color = citron
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.square
      ..style = PaintingStyle.stroke;
    const l = 46.0;
    for (final (coin, dx, dy) in [
      (zone.topLeft, 1, 1),
      (zone.topRight, -1, 1),
      (zone.bottomLeft, 1, -1),
      (zone.bottomRight, -1, -1),
    ]) {
      canvas.drawPath(
          Path()
            ..moveTo(coin.dx + l * dx, coin.dy)
            ..lineTo(coin.dx, coin.dy)
            ..lineTo(coin.dx, coin.dy + l * dy),
          trait);
    }
    final y = zone.top + zone.height * ligne.value;
    canvas.drawRect(Rect.fromLTRB(zone.left, y - 5, zone.right, y + 7),
        Paint()..color = citron.withOpacity(0.25));
    canvas.drawLine(
        Offset(zone.left, y), Offset(zone.right, y), trait..strokeWidth = 3);
  }

  @override
  bool shouldRepaint(_PeintreVisee ancien) => false;
}
