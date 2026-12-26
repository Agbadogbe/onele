import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../utils/dates.dart';

/// Largeur de lecture confortable. Au-delà (tablette, téléphone en paysage),
/// le contenu est centré plutôt qu'étiré : une ligne de 900 px ne se lit pas.
const double largeurLecture = 560;

/// Marge latérale qui recentre le contenu dès que l'écran dépasse cette
/// largeur. Elle se pose sur le `padding` d'une liste : la zone de défilement
/// garde toute la largeur, donc le geste aussi, et seul le contenu est centré.
///
/// En paysage, elle contourne aussi l'encoche et les coins arrondis.
double margeLaterale(BuildContext context, {double minimum = 16}) {
  final reste = (MediaQuery.sizeOf(context).width - largeurLecture) / 2;
  final encoche = MediaQuery.viewPaddingOf(context);
  return [reste, minimum, encoche.left, encoche.right].reduce(math.max);
}

/// Vrai sur un écran bas de plafond (téléphone en paysage), où un en-tête
/// complet mangerait le tiers de la hauteur utile.
bool ecranBas(BuildContext context) => MediaQuery.sizeOf(context).height < 520;

/// Centre un contenu non défilant dans la largeur de lecture.
///
/// `heightFactor: 1` est indispensable : sans lui le widget s'étirerait aussi
/// en hauteur, et une barre de navigation, qui se dimensionne sur son enfant,
/// occuperait tout l'écran.
class ZoneLecture extends StatelessWidget {
  final Widget child;

  const ZoneLecture({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Center(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: largeurLecture),
        child: child,
      ),
    );
  }
}

/// Initiales sur fond neutre. La couleur est réservée à ce qui a un sens.
class Avatar extends StatelessWidget {
  final String prenom;
  final String nom;
  final double taille;

  const Avatar({
    super.key,
    required this.prenom,
    required this.nom,
    this.taille = 40,
  });

  @override
  Widget build(BuildContext context) {
    final initiales =
        '${prenom.isNotEmpty ? prenom[0] : ''}'
                '${nom.isNotEmpty ? nom[0] : ''}'
            .toUpperCase();

    return Container(
      width: taille,
      height: taille,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: Color(0xFFE6E6E4),
        shape: BoxShape.circle,
      ),
      child: Text(
        initiales.isEmpty ? '?' : initiales,
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          color: AppColors.texte2,
          fontSize: taille * 0.36,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

/// Feuillet d'éphéméride : le jour en grand, le mois dessous. Le même objet
/// ouvre chaque demande sur l'espace web.
class Jour extends StatelessWidget {
  final DateTime date;

  const Jour({super.key, required this.date});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 48,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(6),
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.traitFort),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Text(
              '${date.day}',
              textScaler: TextScaler.noScaling,
              style: const TextStyle(
                fontSize: 19,
                height: 1.2,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Container(
            width: double.infinity,
            color: AppColors.relief,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(vertical: 1),
            child: Text(
              moisCourt(date),
              textScaler: TextScaler.noScaling,
              style: const TextStyle(fontSize: 12.5, color: AppColors.texte2),
            ),
          ),
        ],
      ),
    );
  }
}

/// Un point et un mot : le mot porte l'information, la couleur la double.
/// Un cercle évidé signale ce qui attend encore.
class Statut extends StatelessWidget {
  final String libelle;
  final Color couleur;
  final bool ouvert;

  const Statut({
    super.key,
    required this.libelle,
    required this.couleur,
    this.ouvert = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: ouvert ? null : couleur,
            border: ouvert ? Border.all(color: couleur, width: 2) : null,
          ),
        ),
        const SizedBox(width: 7),
        Text(libelle, style: AppText.petit),
      ],
    );
  }
}

/// Écran vide : un titre, une explication et une action facultative.
class EmptyState extends StatelessWidget {
  final String titre;
  final String texte;
  final Widget? action;

  const EmptyState({
    super.key,
    required this.titre,
    required this.texte,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: margeLaterale(context, minimum: 20),
        vertical: 32,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titre, style: AppText.section),
          const SizedBox(height: 4),
          Text(texte, style: AppText.corps.copyWith(color: AppColors.texte2)),
          if (action != null) ...[const SizedBox(height: 20), action!],
        ],
      ),
    );
  }
}

/// Message d'erreur, avec un nouvel essai quand il a un sens.
class ErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback? onReessayer;

  const ErrorBanner({super.key, required this.message, this.onReessayer});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.controle),
          border: Border.all(color: AppColors.non),
        ),
        child: Row(
          children: [
            const Icon(Icons.error_outline, size: 20, color: AppColors.non),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: AppText.petit.copyWith(color: AppColors.non),
              ),
            ),
            if (onReessayer != null)
              TextButton(
                onPressed: onReessayer,
                child: const Text('Réessayer'),
              ),
          ],
        ),
      ),
    );
  }
}

/// Logotype : un anneau surmonté d'un accent aigu, le « Ó » d'Onélé réduit à
/// deux formes. Même tracé que sur le web et que dans l'icône de l'application.
class Marque extends StatelessWidget {
  final double hauteur;

  const Marque({super.key, this.hauteur = 26});

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size(hauteur * 56 / 74, hauteur),
    painter: const _TraceMarque(),
  );
}

class _TraceMarque extends CustomPainter {
  const _TraceMarque();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.height / 74);
    canvas.translate(-22, -10);
    final trait = Paint()
      ..color = AppColors.encre
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9.5
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(const Offset(50, 59), 20, trait);
    canvas.drawLine(const Offset(48.5, 29), const Offset(61, 17.5), trait);
  }

  @override
  bool shouldRepaint(_TraceMarque ancien) => false;
}

/// La marque et le nom, côte à côte.
class Wordmark extends StatelessWidget {
  const Wordmark({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Marque(),
        SizedBox(width: 9),
        Text(
          'Onélé',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

/// En-tête d'un onglet : le nom de l'écran, sur le fond de l'application.
class EnTete extends StatelessWidget {
  final String titre;
  final Widget? action;
  final Widget? bas;

  const EnTete({super.key, required this.titre, this.action, this.bas});

  @override
  Widget build(BuildContext context) {
    final marge = margeLaterale(context);
    final bref = ecranBas(context);

    return SafeArea(
      bottom: false,
      // Les côtés sont déjà comptés dans la marge.
      left: false,
      right: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          marge,
          bref ? 6 : 14,
          marge,
          bref ? 6 : 12,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConstrainedBox(
              // La hauteur d'un bouton : le titre reste en place avec ou sans action.
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(titre, style: AppText.titre),
                    ),
                  ),
                  ?action,
                ],
              ),
            ),
            if (bas != null) ...[const SizedBox(height: 10), bas!],
          ],
        ),
      ),
    );
  }
}

/// Bouton de l'action principale : un par écran.
class PrimaryButton extends StatelessWidget {
  final String libelle;
  final VoidCallback? onPressed;
  final bool chargement;

  const PrimaryButton({
    super.key,
    required this.libelle,
    required this.onPressed,
    this.chargement = false,
  });

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: chargement ? null : onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.encre,
        foregroundColor: Colors.white,
        disabledBackgroundColor: AppColors.encre.withValues(alpha: 0.5),
        disabledForegroundColor: Colors.white,
        minimumSize: const Size.fromHeight(50),
        textStyle: const TextStyle(
          fontFamily: familleTexte,
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.controle),
        ),
      ),
      child: chargement
          ? const SizedBox(
              height: 20,
              width: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : Text(libelle),
    );
  }
}

/// Surface blanche cernée d'un filet. Les lignes d'une liste y sont posées les
/// unes sous les autres plutôt que détachées en autant de cartes.
class Bloc extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const Bloc({super.key, required this.child, this.padding = EdgeInsets.zero});

  @override
  Widget build(BuildContext context) {
    final rayon = BorderRadius.circular(AppRadius.bloc);
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: rayon,
        border: Border.all(color: AppColors.trait),
      ),
      child: Material(
        color: AppColors.surface,
        borderRadius: rayon,
        clipBehavior: Clip.antiAlias,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Une ligne d'un long bloc défilant : seules la première et la dernière
/// portent les arrondis, ce qui permet de construire la liste à la demande.
class LigneDeBloc extends StatelessWidget {
  final int rang;
  final int total;
  final bool surbrillance;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final Widget child;

  const LigneDeBloc({
    super.key,
    required this.rang,
    required this.total,
    required this.child,
    this.surbrillance = false,
    this.onTap,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
  });

  @override
  Widget build(BuildContext context) {
    final rayon = BorderRadius.vertical(
      top: Radius.circular(rang == 0 ? AppRadius.bloc : 0),
      bottom: Radius.circular(rang == total - 1 ? AppRadius.bloc : 0),
    );

    return ClipRRect(
      borderRadius: rayon,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        color: surbrillance ? AppColors.encreVoile : AppColors.surface,
        child: Material(
          type: MaterialType.transparency,
          child: Semantics(
            button: onTap != null,
            child: InkWell(
              onTap: onTap,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (rang > 0) const Divider(),
                  Padding(padding: padding, child: child),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Filtres en ligne : le choix courant est souligné, comme sur le web.
class Filtres extends StatelessWidget {
  final List<(String, String, int?)> choix;
  final String actif;
  final ValueChanged<String> onChange;
  final double marge;

  const Filtres({
    super.key,
    required this.choix,
    required this.actif,
    required this.onChange,
    required this.marge,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: marge - 10),
      child: Row(
        children: [
          for (final (cle, libelle, nombre) in choix)
            Semantics(
              button: true,
              selected: cle == actif,
              child: InkWell(
                onTap: () => onChange(cle),
                borderRadius: BorderRadius.circular(AppRadius.controle),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          width: 2,
                          color: cle == actif
                              ? AppColors.encre
                              : Colors.transparent,
                        ),
                      ),
                    ),
                    child: Text.rich(
                      TextSpan(
                        text: libelle,
                        children: [
                          if (nombre != null)
                            TextSpan(
                              text: ' $nombre',
                              style: const TextStyle(
                                fontWeight: FontWeight.w400,
                                color: AppColors.texte3,
                              ),
                            ),
                        ],
                      ),
                      style: cle == actif
                          ? AppText.fort
                          : AppText.corps.copyWith(color: AppColors.texte2),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Titre d'un groupe.
class TitreSection extends StatelessWidget {
  final String libelle;

  const TitreSection(this.libelle, {super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 28, 2, 10),
    child: Semantics(
      header: true,
      child: Text(libelle, style: AppText.section),
    ),
  );
}

/// Un libellé à gauche, sa valeur à droite.
class LigneValeur extends StatelessWidget {
  final String libelle;
  final String valeur;
  final bool premiere;

  const LigneValeur({
    super.key,
    required this.libelle,
    required this.valeur,
    this.premiere = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (!premiere) const Divider(indent: 14, endIndent: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              Text(
                libelle,
                style: AppText.corps.copyWith(color: AppColors.texte2),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  valeur,
                  textAlign: TextAlign.end,
                  style: AppText.fort,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Rangée de réglage : icône, libellé, valeur, et ce qu'on peut en faire.
class LigneReglage extends StatelessWidget {
  final IconData icone;
  final String libelle;
  final String? valeur;
  final Widget? fin;
  final VoidCallback? onTap;
  final bool premiere;

  const LigneReglage({
    super.key,
    required this.icone,
    required this.libelle,
    this.valeur,
    this.fin,
    this.onTap,
    this.premiere = false,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (!premiere) const Divider(indent: 48),
        Semantics(
          button: onTap != null,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Icon(icone, size: 20, color: AppColors.texte2),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(libelle, style: AppText.corps),
                          if (valeur != null)
                            Text(
                              valeur!,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppText.discret,
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    fin ??
                        (onTap == null
                            ? const SizedBox.shrink()
                            : const Icon(
                                Icons.chevron_right,
                                size: 20,
                                color: AppColors.texte3,
                              )),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Lignes d'attente : la page garde sa structure au lieu de sauter quand les
/// données arrivent.
class Squelette extends StatelessWidget {
  final int lignes;

  const Squelette({super.key, this.lignes = 5});

  static Widget _trait(double largeur) => FractionallySizedBox(
    widthFactor: largeur,
    child: Container(
      height: 12,
      decoration: BoxDecoration(
        color: AppColors.relief,
        borderRadius: BorderRadius.circular(4),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Chargement',
      child: Bloc(
        child: Column(
          children: [
            for (var i = 0; i < lignes; i++) ...[
              if (i > 0) const Divider(),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 44,
                      decoration: BoxDecoration(
                        color: AppColors.relief,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _trait(0.4),
                          const SizedBox(height: 9),
                          _trait(0.75),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
