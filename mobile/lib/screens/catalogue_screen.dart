import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/materiel.dart';
import '../services/onele_api.dart';
import '../services/realtime_provider.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../widgets/common.dart';
import 'new_demande_screen.dart';

/// L'inventaire, côté employé : ce qu'on peut demander, et ce qu'il en reste.
/// Sans cet écran, il fallait ouvrir le formulaire pour découvrir le stock.
class CatalogueScreen extends StatefulWidget {
  const CatalogueScreen({super.key});

  @override
  State<CatalogueScreen> createState() => _CatalogueScreenState();
}

class _CatalogueScreenState extends State<CatalogueScreen> {
  final _api = OneleApi();
  final _recherche = TextEditingController();

  List<Materiel>? _materiels;
  String? _erreur;
  String _categorie = 'Tout';

  @override
  void initState() {
    super.initState();
    _charger();
    _recherche.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _recherche.dispose();
    super.dispose();
  }

  Future<void> _charger() async {
    try {
      final liste = await _api.materiels();
      if (!mounted) return;
      setState(() {
        _materiels = liste;
        _erreur = null;
      });
    } catch (e) {
      if (mounted) setState(() => _erreur = e.toString());
    }
  }

  List<String> get _categories {
    final vues = <String>{};
    for (final m in _materiels ?? <Materiel>[]) {
      final c = m.categorie;
      if (c != null && c.isNotEmpty) vues.add(c);
    }
    return ['Tout', ...vues.toList()..sort()];
  }

  List<Materiel> get _filtres {
    final terme = _recherche.text.trim().toLowerCase();

    return (_materiels ?? <Materiel>[]).where((m) {
      if (_categorie != 'Tout' && m.categorie != _categorie) return false;
      if (terme.isEmpty) return true;
      return m.nom.toLowerCase().contains(terme) ||
          (m.description ?? '').toLowerCase().contains(terme) ||
          (m.categorie ?? '').toLowerCase().contains(terme);
    }).toList();
  }

  Future<void> _demander(Materiel materiel) async {
    final cree = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => NewDemandeScreen(
          typeInitial: 'materiel',
          materielInitialId: materiel.id,
        ),
      ),
    );
    if (cree != true || !mounted) return;
    // La nouvelle demande doit aussi apparaître dans « Mes demandes ».
    context.read<RealtimeProvider>().signalerChangement();
    await _charger();
  }

  @override
  Widget build(BuildContext context) {
    final marge = margeLaterale(context);
    final liste = _filtres;

    return Scaffold(
      body: Column(
        children: [
          EnTete(
            titre: 'Matériel',
            bas: ecranBas(context)
                ? null
                : TextField(
                    controller: _recherche,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Rechercher',
                      prefixIcon: const Icon(
                        Icons.search,
                        size: 20,
                        color: AppColors.texte2,
                      ),
                      suffixIcon: _recherche.text.isEmpty
                          ? null
                          : IconButton(
                              onPressed: _recherche.clear,
                              tooltip: 'Effacer',
                              icon: const Icon(Icons.close, size: 20),
                            ),
                    ),
                  ),
          ),
          if (_materiels != null && _categories.length > 2)
            SizedBox(
              width: double.infinity,
              child: Filtres(
                marge: marge,
                actif: _categorie,
                onChange: (c) => setState(() => _categorie = c),
                choix: [for (final c in _categories) (c, c, null)],
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _charger,
              color: AppColors.encre,
              child: CustomScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  if (_erreur != null)
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(marge, 12, marge, 0),
                      sliver: SliverToBoxAdapter(
                        child: ErrorBanner(
                          message: _erreur!,
                          onReessayer: _charger,
                        ),
                      ),
                    ),
                  if (_materiels == null)
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(marge, 12, marge, 24),
                      sliver: SliverToBoxAdapter(
                        child: _erreur == null ? const Squelette() : null,
                      ),
                    )
                  else if (liste.isEmpty)
                    SliverToBoxAdapter(
                      child: EmptyState(
                        titre: 'Rien ne correspond',
                        texte: _recherche.text.isEmpty
                            ? 'Aucun matériel dans cette catégorie.'
                            : 'Essayez un autre mot, ou changez de catégorie.',
                      ),
                    )
                  else
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(marge, 12, marge, 28),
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
                            onTap: liste[i].quantiteDisponible == 0
                                ? null
                                : () => _demander(liste[i]),
                            child: _LigneMateriel(
                              materiel: liste[i],
                              onDemander: () => _demander(liste[i]),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LigneMateriel extends StatelessWidget {
  final Materiel materiel;
  final VoidCallback onDemander;

  const _LigneMateriel({required this.materiel, required this.onDemander});

  /// Trois paliers, parce que « 2 restants » n'appelle pas la même décision
  /// que « 18 disponibles ».
  static Statut _stock(int quantite) {
    if (quantite == 0) {
      return const Statut(libelle: 'Épuisé', couleur: AppColors.non);
    }
    if (quantite <= 3) {
      return Statut(
        libelle: pluriel(quantite, 'restant'),
        couleur: AppColors.attente,
        ouvert: true,
      );
    }
    return Statut(
      libelle: pluriel(quantite, 'disponible'),
      couleur: AppColors.ok,
    );
  }

  @override
  Widget build(BuildContext context) {
    final epuise = materiel.quantiteDisponible == 0;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                materiel.nom,
                style: AppText.fort.copyWith(
                  color: epuise ? AppColors.texte2 : null,
                ),
              ),
              if (materiel.description != null)
                Text(materiel.description!, style: AppText.petit)
              else if (materiel.categorie != null)
                Text(materiel.categorie!, style: AppText.petit),
              const SizedBox(height: 2),
              _stock(materiel.quantiteDisponible),
            ],
          ),
        ),
        if (!epuise) ...[
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: onDemander,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 14),
            ),
            child: Text('Demander', semanticsLabel: 'Demander ${materiel.nom}'),
          ),
        ],
      ],
    );
  }
}
