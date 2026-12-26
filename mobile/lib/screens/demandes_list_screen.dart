import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/activite.dart';
import '../models/demande.dart';
import '../services/auth_provider.dart';
import '../services/onele_api.dart';
import '../services/realtime_provider.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../widgets/common.dart';
import '../widgets/planning.dart';
import '../widgets/status_badge.dart';
import 'demande_detail_screen.dart';
import 'home_shell.dart';
import 'new_demande_screen.dart';

class DemandesListScreen extends StatefulWidget {
  const DemandesListScreen({super.key});

  @override
  State<DemandesListScreen> createState() => _DemandesListScreenState();
}

class _DemandesListScreenState extends State<DemandesListScreen> {
  final _api = OneleApi();
  List<Demande> _demandes = [];
  MonActivite? _activite;
  bool _loading = true;
  bool _erreur = false;
  String _filtre = 'toutes';

  StreamSubscription<Demande>? _ecoute;
  StreamSubscription<void>? _reprise;
  final _recentes = <int>{};
  final _minuteries = <Timer>[];

  @override
  void initState() {
    super.initState();
    _load();

    // Verdict rendu depuis l'espace web : la carte bascule sur place, sans
    // rechargement ni geste de l'utilisateur.
    _ecoute = context.read<RealtimeProvider>().demandesTraitees.listen(
      _appliquerVerdict,
    );
    _reprise = context.read<RealtimeProvider>().reprises.listen(
      (_) => _load(discret: true),
    );
  }

  @override
  void dispose() {
    _ecoute?.cancel();
    _reprise?.cancel();
    for (final minuterie in _minuteries) {
      minuterie.cancel();
    }
    super.dispose();
  }

  void _appliquerVerdict(Demande demande) {
    if (!mounted) return;

    setState(() {
      final position = _demandes.indexWhere((d) => d.id == demande.id);
      if (position == -1) {
        _demandes = [demande, ..._demandes];
      } else {
        _demandes = [..._demandes]..[position] = demande;
      }
      _recentes.add(demande.id);
    });

    // Le solde et le rythme bougent aussi : on les redemande discrètement.
    unawaited(
      _api.monActivite().then((a) {
        if (mounted) setState(() => _activite = a);
      }, onError: (_) {}),
    );

    // La mise en évidence s'efface d'elle-même après quelques secondes.
    _minuteries.add(
      Timer(const Duration(milliseconds: 2600), () {
        if (!mounted) return;
        setState(() => _recentes.remove(demande.id));
      }),
    );
  }

  /// [discret] : rattrapage en arrière-plan, qui se tait s'il échoue.
  Future<void> _load({bool discret = false}) async {
    // Un rafraîchissement garde la liste à l'écran : seul le premier
    // chargement montre les lignes d'attente.
    if (_demandes.isEmpty) setState(() => _loading = true);
    try {
      // Les deux appels partent ensemble : l'accueil n'attend pas deux allers-retours.
      final (toutes, activite) = await (
        _api.mesDemandes(),
        _api.monActivite(),
      ).wait;
      if (!mounted) return;
      setState(() {
        _demandes = toutes;
        _activite = activite;
        _loading = false;
        _erreur = false;
      });
    } catch (_) {
      if (!mounted || (discret && _demandes.isNotEmpty)) return;
      setState(() {
        _loading = false;
        _erreur = true;
      });
    }
  }

  List<Demande> get _filtrees => _filtre == 'toutes'
      ? _demandes
      : _demandes.where((d) => d.statut == _filtre).toList();

  int _compte(String statut) =>
      _demandes.where((d) => d.statut == statut).length;

  Future<void> _ouvrir(Demande demande) async {
    final change = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => DemandeDetailScreen(demandeId: demande.id),
      ),
    );
    if (change == true && mounted) {
      context.read<RealtimeProvider>().signalerChangement();
    }
  }

  Future<void> _creer() async {
    final cree = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => const NewDemandeScreen()));
    if (cree == true && mounted) {
      context.read<RealtimeProvider>().signalerChangement();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final liste = _filtrees;
    final marge = margeLaterale(context);
    final vide = !_loading && !_erreur && _demandes.isEmpty;

    return Scaffold(
      body: Column(
        children: [
          EnTete(
            titre: 'Mes demandes',
            action: Semantics(
              button: true,
              label: 'Ouvrir mon profil',
              excludeSemantics: true,
              child: InkResponse(
                onTap: () => Onglets.of(context)?.allerA(3),
                radius: 26,
                child: Avatar(prenom: user?.prenom ?? '', nom: user?.nom ?? ''),
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              color: AppColors.encre,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  if (_erreur)
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(marge, 4, marge, 12),
                      sliver: SliverToBoxAdapter(
                        child: ErrorBanner(
                          message: 'Vos demandes n’ont pas pu être chargées.',
                          onReessayer: _load,
                        ),
                      ),
                    ),
                  if (_loading)
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(marge, 4, marge, 24),
                      sliver: const SliverToBoxAdapter(child: Squelette()),
                    )
                  else if (vide)
                    SliverToBoxAdapter(
                      child: EmptyState(
                        titre: 'Aucune demande',
                        texte: 'Congé, permission ou matériel : vos demandes et leur réponse s’afficheront ici.',
                        action: PrimaryButton(
                          libelle: 'Nouvelle demande',
                          onPressed: _creer,
                        ),
                      ),
                    )
                  // Le planning et les filtres défilent avec la liste : ils
                  // rendent la hauteur au contenu dès qu'on descend.
                  else if (_demandes.isNotEmpty) ...[
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(marge, 0, marge, 0),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          children: [
                            MonPlanning(demandes: _demandes),
                            if (_activite != null) ...[
                              const SizedBox(height: 12),
                              _Reperes(activite: _activite!),
                            ],
                          ],
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.only(top: 14, bottom: 12),
                      sliver: SliverToBoxAdapter(
                        child: Filtres(
                          marge: marge,
                          actif: _filtre,
                          onChange: (cle) => setState(() => _filtre = cle),
                          choix: [
                            ('toutes', 'Toutes', _demandes.length),
                            ('en_attente', 'En attente', _compte('en_attente')),
                            ('validee', 'Validées', _compte('validee')),
                            ('refusee', 'Refusées', _compte('refusee')),
                          ],
                        ),
                      ),
                    ),
                    if (liste.isEmpty)
                      const SliverToBoxAdapter(
                        child: EmptyState(
                          titre: 'Rien dans ce filtre',
                          texte: 'Vos autres demandes sont dans « Toutes ».',
                        ),
                      )
                    else
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(marge, 0, marge, 96),
                        sliver: DecoratedSliver(
                          position: DecorationPosition.foreground,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(AppRadius.bloc),
                            border: Border.all(color: AppColors.trait),
                          ),
                          sliver: SliverList.builder(
                            itemCount: liste.length,
                            itemBuilder: (context, i) => LigneDeBloc(
                              rang: i,
                              total: liste.length,
                              surbrillance: _recentes.contains(liste[i].id),
                              onTap: () => _ouvrir(liste[i]),
                              child: _LigneDemande(demande: liste[i]),
                            ),
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
      // L'écran vide porte déjà son propre bouton : pas de doublon ici.
      floatingActionButton: vide
          ? null
          : FloatingActionButton.extended(
              onPressed: _creer,
              icon: const Icon(Icons.add),
              label: const Text('Nouvelle demande'),
            ),
    );
  }
}

/// Les trois réponses qu'on vient chercher : ce qui m'est accordé, dans combien de
/// temps on me répond, quand je pars.
class _Reperes extends StatelessWidget {
  final MonActivite activite;

  const _Reperes({required this.activite});

  @override
  Widget build(BuildContext context) {
    final delai = formaterDelai(activite.delaiReponseMoyenHeures);
    final prochaine = activite.prochaineDemande;

    return Bloc(
      child: Column(
        children: [
          LigneValeur(
            premiere: true,
            libelle: 'Congés validés en ${DateTime.now().year}',
            valeur: pluriel(activite.joursCongesPris, 'jour'),
          ),
          if (delai != null)
            LigneValeur(libelle: 'Délai de réponse moyen', valeur: delai),
          LigneValeur(
            libelle: 'Prochaine échéance',
            valeur: prochaine == null
                ? 'Rien de prévu'
                : echeance(prochaine.dateDebut),
          ),
        ],
      ),
    );
  }
}

class _LigneDemande extends StatelessWidget {
  final Demande demande;

  const _LigneDemande({required this.demande});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Jour(date: demande.dateDebut),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(typeLabel(demande.type), style: AppText.fort),
                  ),
                  StatusBadge(statut: demande.statut),
                ],
              ),
              Text(demande.resumeDetail, style: AppText.petit),
              Text(
                'Déposée ${ilYA(demande.createdAt)}',
                style: AppText.discret,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
