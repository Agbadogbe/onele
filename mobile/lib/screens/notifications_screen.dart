import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_notification.dart';
import '../services/onele_api.dart';
import '../services/realtime_provider.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../widgets/common.dart';
import 'demande_detail_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _api = OneleApi();
  List<AppNotification> _notifications = [];
  bool _loading = true;
  bool _erreur = false;

  StreamSubscription<AppNotification>? _ecoute;
  StreamSubscription<void>? _reprise;
  final _recentes = <int>{};
  final _minuteries = <Timer>[];

  @override
  void initState() {
    super.initState();
    _load();

    // Poussée par le serveur : la notification se pose en tête de liste.
    _ecoute = context.read<RealtimeProvider>().notificationsRecues.listen(
      _inserer,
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

  void _inserer(AppNotification notification) {
    if (!mounted) return;

    setState(() {
      if (_notifications.any((n) => n.id == notification.id)) return;
      _notifications = [notification, ..._notifications];
      _recentes.add(notification.id);
    });

    _minuteries.add(
      Timer(const Duration(milliseconds: 2600), () {
        if (!mounted) return;
        setState(() => _recentes.remove(notification.id));
      }),
    );
  }

  /// [discret] : rattrapage en arrière-plan, qui se tait s'il échoue.
  Future<void> _load({bool discret = false}) async {
    if (_notifications.isEmpty) setState(() => _loading = true);
    try {
      final n = await _api.notifications();
      if (!mounted) return;
      setState(() {
        _notifications = n;
        _loading = false;
        _erreur = false;
      });
    } catch (_) {
      if (!mounted || (discret && _notifications.isNotEmpty)) return;
      setState(() {
        _loading = false;
        _erreur = true;
      });
    }
  }

  Future<void> _toutMarquerLu() async {
    // La liste bascule tout de suite ; si le serveur refuse, le rechargement
    // qui suit remet les pastilles là où elles doivent être.
    setState(() {
      _notifications = [
        for (final n in _notifications)
          AppNotification(
            id: n.id,
            demandeId: n.demandeId,
            message: n.message,
            lue: true,
            createdAt: n.createdAt,
          ),
      ];
    });
    context.read<RealtimeProvider>().viderCompteur();

    try {
      await _api.marquerToutesLues();
    } catch (_) {
      await _load();
      if (mounted) await context.read<RealtimeProvider>().rafraichirNonLues();
    }
  }

  Future<void> _ouvrir(AppNotification n) async {
    if (!n.lue) {
      await _api.marquerNotificationLue(n.id);
      if (!mounted) return;
      context.read<RealtimeProvider>().marquerUneLue();
      _load();
    }
    if (n.demandeId != null && mounted) {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => DemandeDetailScreen(demandeId: n.demandeId!),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final nonLues = _notifications.where((n) => !n.lue).length;
    final enDirect = context.watch<RealtimeProvider>().connecte;
    final marge = margeLaterale(context);

    return Scaffold(
      body: Column(
        children: [
          EnTete(
            titre: 'Alertes',
            // Tant qu'il reste des non lues, l'action a la place ; le témoin de
            // liaison prend le relais ensuite.
            action: nonLues > 0
                ? TextButton(
                    onPressed: _toutMarquerLu,
                    // Le texte s'aligne sur le bord des blocs.
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    child: const Text('Tout marquer comme lu'),
                  )
                : enDirect
                ? const Statut(libelle: 'En direct', couleur: AppColors.ok)
                : null,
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
                          message: 'Vos alertes n’ont pas pu être chargées.',
                          onReessayer: _load,
                        ),
                      ),
                    ),
                  if (_loading)
                    SliverPadding(
                      padding: EdgeInsets.symmetric(horizontal: marge),
                      sliver: const SliverToBoxAdapter(child: Squelette()),
                    )
                  else if (_notifications.isEmpty && !_erreur)
                    const SliverToBoxAdapter(
                      child: EmptyState(
                        titre: 'Aucune alerte',
                        texte: 'Vous serez prévenu ici dès qu’une de vos demandes sera traitée.',
                      ),
                    )
                  else if (_notifications.isNotEmpty)
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(marge, 0, marge, 28),
                      sliver: DecoratedSliver(
                        position: DecorationPosition.foreground,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(AppRadius.bloc),
                          border: Border.all(color: AppColors.trait),
                        ),
                        sliver: SliverList.builder(
                          itemCount: _notifications.length,
                          itemBuilder: (context, i) => LigneDeBloc(
                            rang: i,
                            total: _notifications.length,
                            surbrillance: _recentes.contains(
                              _notifications[i].id,
                            ),
                            onTap: () => _ouvrir(_notifications[i]),
                            child: _LigneAlerte(
                              notification: _notifications[i],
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

/// Une alerte non lue est en gras et porte un point ; lue, elle s'efface.
class _LigneAlerte extends StatelessWidget {
  final AppNotification notification;

  const _LigneAlerte({required this.notification});

  @override
  Widget build(BuildContext context) {
    final lue = notification.lue;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                notification.message,
                style: lue
                    ? AppText.corps.copyWith(color: AppColors.texte2)
                    : AppText.fort,
              ),
              Text(ilYA(notification.createdAt), style: AppText.discret),
            ],
          ),
        ),
        if (!lue)
          Semantics(
            label: 'Non lue',
            child: Container(
              margin: const EdgeInsets.only(left: 12, top: 7),
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: AppColors.encre,
                shape: BoxShape.circle,
              ),
            ),
          ),
      ],
    );
  }
}
