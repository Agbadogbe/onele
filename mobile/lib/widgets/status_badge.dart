import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'common.dart';

/// Le statut d'une demande, écrit comme sur l'espace web.
class StatusBadge extends StatelessWidget {
  final String statut;

  const StatusBadge({super.key, required this.statut});

  @override
  Widget build(BuildContext context) => Statut(
    libelle: statutLabel(statut),
    couleur: statutColor(statut),
    ouvert: statut == 'en_attente',
  );
}
