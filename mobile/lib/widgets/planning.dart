import 'package:flutter/material.dart';

import '../models/demande.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import 'common.dart';

/// Les quatre semaines à venir sur une page de calendrier. Une absence validée
/// est pleine, une absence qui attend une réponse est hachurée : c'est le code
/// du planning des RH sur l'espace web.
class MonPlanning extends StatelessWidget {
  final List<Demande> demandes;

  const MonPlanning({super.key, required this.demandes});

  static const _jours = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    final aujourdhui = DateUtils.dateOnly(DateTime.now());
    final debut = lundi(aujourdhui);
    final fin = ajouterJours(debut, 27);
    final absences = [
      for (final d in demandes)
        if (d.type != 'materiel' &&
            d.statut != 'refusee' &&
            !d.dateFin.isBefore(debut) &&
            !d.dateDebut.isAfter(fin))
          d,
    ];

    // Le même jour, une absence validée l'emporte sur une demande en attente ;
    // à statut égal, la plus longue reste d'un seul tenant.
    int poids(Demande d) =>
        (d.statut == 'validee' ? 1000 : 0) + ecartJours(d.dateDebut, d.dateFin);
    Demande? le(DateTime jour) {
      Demande? trouvee;
      for (final d in absences) {
        if (jour.isBefore(DateUtils.dateOnly(d.dateDebut))) continue;
        if (jour.isAfter(DateUtils.dateOnly(d.dateFin))) continue;
        if (trouvee == null || poids(d) > poids(trouvee)) trouvee = d;
      }
      return trouvee;
    }

    return Semantics(
      container: true,
      label: absences.isEmpty
          ? 'Planning des quatre prochaines semaines, aucune absence'
          : 'Planning des quatre prochaines semaines : ${absences.map((d) => '${typeLabel(d.type)}, ${formaterPeriode(d.dateDebut, d.dateFin)}, ${statutLabel(d.statut).toLowerCase()}').join(' ; ')}',
      child: ExcludeSemantics(
        child: Bloc(
          padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text('Mes absences', style: AppText.section),
                    ),
                    Text(
                      '${jourMois(debut)} au ${jourMois(fin)}',
                      style: AppText.discret,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final j in _jours)
                    Expanded(
                      child: Text(
                        j,
                        textAlign: TextAlign.center,
                        style: AppText.discret,
                      ),
                    ),
                ],
              ),
              for (var semaine = 0; semaine < 4; semaine++)
                Row(
                  children: [
                    for (var j = 0; j < 7; j++)
                      Expanded(
                        child: _Case(
                          jour: ajouterJours(debut, semaine * 7 + j),
                          aujourdhui: aujourdhui,
                          absence: le(ajouterJours(debut, semaine * 7 + j)),
                          veille: j == 0
                              ? null
                              : le(ajouterJours(debut, semaine * 7 + j - 1)),
                          lendemain: j == 6
                              ? null
                              : le(ajouterJours(debut, semaine * 7 + j + 1)),
                        ),
                      ),
                  ],
                ),
              const SizedBox(height: 10),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Wrap(
                  spacing: 18,
                  runSpacing: 4,
                  children: [
                    _Cle(libelle: 'Validée', validee: true),
                    _Cle(libelle: 'En attente', validee: false),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Case extends StatelessWidget {
  final DateTime jour;
  final DateTime aujourdhui;
  final Demande? absence;
  final Demande? veille;
  final Demande? lendemain;

  const _Case({
    required this.jour,
    required this.aujourdhui,
    required this.absence,
    required this.veille,
    required this.lendemain,
  });

  @override
  Widget build(BuildContext context) {
    final a = absence;
    final validee = a?.statut == 'validee';
    final jourJ = DateUtils.isSameDay(jour, aujourdhui);
    final couleur = validee
        ? Colors.white
        : a != null
        ? AppColors.encre
        : jourJ
        ? Colors.white
        : jour.isBefore(aujourdhui) || jour.weekday > 5
        ? AppColors.texte3
        : AppColors.texte;

    final chiffre = Container(
      width: 28,
      height: 26,
      alignment: Alignment.center,
      decoration: jourJ
          ? BoxDecoration(
              color: a == null ? AppColors.texte : null,
              borderRadius: BorderRadius.circular(6),
              border: a == null ? null : Border.all(color: couleur, width: 1.5),
            )
          : null,
      child: Text(
        '${jour.day}',
        textScaler: TextScaler.noScaling,
        style: TextStyle(
          fontSize: 15,
          color: couleur,
          fontWeight: a != null || jourJ ? FontWeight.w500 : FontWeight.w400,
        ),
      ),
    );

    return Container(
      height: 32,
      margin: const EdgeInsets.symmetric(vertical: 2),
      alignment: Alignment.center,
      child: a == null
          ? chiffre
          : ClipRRect(
              borderRadius: BorderRadius.horizontal(
                left: Radius.circular(veille?.id == a.id ? 0 : 6),
                right: Radius.circular(lendemain?.id == a.id ? 0 : 6),
              ),
              child: CustomPaint(
                painter: _Trame(validee: validee, rang: jour.weekday - 1),
                child: Center(child: chiffre),
              ),
            ),
    );
  }
}

/// Aplat pour une absence validée, hachures pour une absence en attente.
class _Trame extends CustomPainter {
  final bool validee;

  /// Place dans la semaine : les hachures se raccordent d'un jour au suivant.
  final int rang;

  const _Trame({required this.validee, this.rang = 0});

  @override
  void paint(Canvas canvas, Size size) {
    final cadre = Offset.zero & size;
    canvas.drawRect(
      cadre,
      Paint()..color = validee ? AppColors.encre : AppColors.encreVoile,
    );
    if (validee) return;

    canvas.clipRect(cadre);
    final trait = Paint()
      ..color = AppColors.encre.withValues(alpha: 0.16)
      ..strokeWidth = 2.5;
    final decalage = (rang * size.width) % 8;
    for (var x = -size.height - decalage; x < size.width; x += 8) {
      canvas.drawLine(
        Offset(x, size.height),
        Offset(x + size.height, 0),
        trait,
      );
    }
  }

  @override
  bool shouldRepaint(_Trame ancien) =>
      ancien.validee != validee || ancien.rang != rang;
}

class _Cle extends StatelessWidget {
  final String libelle;
  final bool validee;

  const _Cle({required this.libelle, required this.validee});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: CustomPaint(
            size: const Size(20, 12),
            painter: _Trame(validee: validee),
          ),
        ),
        const SizedBox(width: 8),
        Text(libelle, style: AppText.petit),
      ],
    );
  }
}

/// La semaine en cours, en une ligne, sur l'écran de connexion.
class SemaineCourante extends StatelessWidget {
  const SemaineCourante({super.key});

  @override
  Widget build(BuildContext context) {
    final aujourdhui = DateTime.now();
    final debut = lundi(aujourdhui);

    return ExcludeSemantics(
      child: Bloc(
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < 7; i++) ...[
                if (i > 0) const VerticalDivider(width: 1),
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final jour = ajouterJours(debut, i);
                      final jourJ = DateUtils.isSameDay(jour, aujourdhui);
                      return Container(
                        color: jourJ
                            ? AppColors.encre
                            : i > 4
                            ? AppColors.fond
                            : null,
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        child: Column(
                          children: [
                            Text(
                              MonPlanning._jours[i],
                              textScaler: TextScaler.noScaling,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: jourJ ? Colors.white : AppColors.texte3,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${jour.day}',
                              textScaler: TextScaler.noScaling,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w500,
                                color: jourJ
                                    ? Colors.white
                                    : i > 4
                                    ? AppColors.texte3
                                    : AppColors.texte,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
