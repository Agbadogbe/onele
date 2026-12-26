import 'package:flutter/material.dart' show DateUtils;
import 'package:intl/intl.dart';

/// Écriture des dates et des délais, la même que sur l'espace web.

DateTime ajouterJours(DateTime d, int n) =>
    DateTime(d.year, d.month, d.day + n);

/// Écart en jours pleins ; l'arrondi absorbe les changements d'heure.
int ecartJours(DateTime de, DateTime a) =>
    (DateUtils.dateOnly(a).difference(DateUtils.dateOnly(de)).inHours / 24)
        .round();

DateTime lundi(DateTime d) => ajouterJours(d, 1 - d.weekday);

String moisCourt(DateTime d) => DateFormat('MMM', 'fr_FR').format(d);

String _quantieme(DateTime d) => d.day == 1 ? '1er' : '${d.day}';

String jourMois(DateTime d) => '${_quantieme(d)} ${moisCourt(d)}';

/// « 4 au 8 janv. 2027 » : le mois et l'année ne sont écrits qu'une fois
/// quand ils sont communs.
String formaterPeriode(DateTime debut, DateTime fin) {
  final terme = '${jourMois(fin)} ${fin.year}';
  if (DateUtils.isSameDay(debut, fin)) return terme;
  if (debut.year != fin.year) {
    return '${jourMois(debut)} ${debut.year} au $terme';
  }
  if (debut.month != fin.month) return '${jourMois(debut)} au $terme';
  return '${_quantieme(debut)} au $terme';
}

/// « demain », « dans 5 jours ».
String echeance(DateTime date) {
  final n = ecartJours(DateTime.now(), date);
  if (n <= 0) return 'aujourd’hui';
  if (n == 1) return 'demain';
  return 'dans $n jours';
}

/// Une heure relative se situe sans lire une date ; au-delà d'une semaine,
/// la date exacte redevient l'information utile.
String ilYA(DateTime date) {
  final ecart = DateTime.now().difference(date);
  if (ecart.inMinutes < 2) return 'à l’instant';
  if (ecart.inMinutes < 60) return 'il y a ${ecart.inMinutes} min';
  if (ecart.inHours < 24) return 'il y a ${ecart.inHours} h';
  if (ecart.inDays == 1) return 'hier';
  if (ecart.inDays < 7) return 'il y a ${ecart.inDays} jours';
  return 'le ${jourMois(date)}';
}

/// Délai en heures, dit de la façon la plus lisible.
String? formaterDelai(double? heures) {
  if (heures == null) return null;
  if (heures < 1) return '${(heures * 60).round()} min';
  if (heures < 48) return '${heures.round()} h';
  return '${(heures / 24).round()} jours';
}

String pluriel(int nombre, String singulier, [String? forme]) =>
    '$nombre ${nombre > 1 ? forme ?? '${singulier}s' : singulier}';
