import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/demande.dart';
import '../services/onele_api.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../widgets/common.dart';
import '../widgets/status_badge.dart';

class DemandeDetailScreen extends StatefulWidget {
  final int demandeId;

  const DemandeDetailScreen({super.key, required this.demandeId});

  @override
  State<DemandeDetailScreen> createState() => _DemandeDetailScreenState();
}

class _DemandeDetailScreenState extends State<DemandeDetailScreen> {
  final _api = OneleApi();
  Demande? _demande;
  bool _loading = true;
  bool _annulation = false;
  String? _error;

  static const _actionLabels = {
    'creation': 'Demande déposée',
    'validee': 'Demande validée',
    'refusee': 'Demande refusée',
  };

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final d = await _api.demande(widget.demandeId);
      if (!mounted) return;
      setState(() {
        _demande = d;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _annuler() async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Annuler la demande ?'),
        content: const Text(
          'Elle sera retirée de la liste des RH. Vous pourrez en déposer une autre.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Retour'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.non),
            child: const Text('Annuler la demande'),
          ),
        ],
      ),
    );
    if (confirme != true) return;

    setState(() => _annulation = true);
    try {
      await _api.annulerDemande(widget.demandeId);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _annulation = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Demande n° ${widget.demandeId}')),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.encre),
            )
          : _error != null
          ? EmptyState(
              titre: 'Chargement impossible',
              texte: _error!,
              action: OutlinedButton(
                onPressed: _load,
                child: const Text('Réessayer'),
              ),
            )
          : _corps(),
    );
  }

  Widget _corps() {
    final d = _demande!;
    final marge = margeLaterale(context);
    final commentaire = d.commentaire ?? '';

    return ListView(
      padding: EdgeInsets.fromLTRB(marge, 4, marge, 32),
      children: [
        Row(
          children: [
            Jour(date: d.dateDebut),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    typeLabel(d.type),
                    style: AppText.titre.copyWith(fontSize: 22),
                  ),
                  StatusBadge(statut: d.statut),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Bloc(
          child: Column(
            children: [
              LigneValeur(
                premiere: true,
                libelle: d.dateDebut == d.dateFin ? 'Date' : 'Période',
                valeur: formaterPeriode(d.dateDebut, d.dateFin),
              ),
              LigneValeur(libelle: 'Détail', valeur: d.resumeDetail),
              if (d.validateur != null)
                LigneValeur(
                  libelle: 'Traitée par',
                  valeur: d.validateur!.nomComplet,
                ),
            ],
          ),
        ),

        // Une phrase se lit alignée à gauche, pas dans la colonne des valeurs.
        if (commentaire.isNotEmpty) ...[
          const TitreSection('Commentaire'),
          Text(commentaire, style: AppText.corps),
        ],

        const TitreSection('Suivi'),
        if (d.historiques.isEmpty)
          const Text('Aucun évènement enregistré', style: AppText.petit)
        else
          Bloc(
            child: Column(
              children: [
                for (final (i, h) in d.historiques.indexed)
                  _Etape(
                    premiere: i == 0,
                    quand: h.dateAction,
                    quoi: _actionLabels[h.action] ?? h.action,
                    qui: h.acteur?.nomComplet,
                  ),
              ],
            ),
          ),

        if (d.statut == 'en_attente') ...[
          const SizedBox(height: 28),
          OutlinedButton(
            onPressed: _annulation ? null : _annuler,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.non,
              side: const BorderSide(color: AppColors.non),
            ),
            child: Text(_annulation ? 'Annulation…' : 'Annuler la demande'),
          ),
        ],
      ],
    );
  }
}

/// Une ligne du registre : quand, quoi, par qui.
class _Etape extends StatelessWidget {
  final bool premiere;
  final DateTime quand;
  final String quoi;
  final String? qui;

  const _Etape({
    required this.premiere,
    required this.quand,
    required this.quoi,
    required this.qui,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (!premiere) const Divider(indent: 14, endIndent: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(quoi, style: AppText.fort),
                    if (qui != null) Text('par $qui', style: AppText.petit),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                '${jourMois(quand)}, ${DateFormat('HH:mm').format(quand)}',
                style: AppText.discret,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
