import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/app_notification.dart';
import '../services/realtime_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'catalogue_screen.dart';
import 'demandes_list_screen.dart';
import 'notifications_screen.dart';
import 'profil_screen.dart';

/// Donne à n'importe quel écran de l'application le moyen de changer d'onglet
/// — l'avatar de l'accueil ouvre ainsi le profil sans empiler de page.
class Onglets extends InheritedWidget {
  final int actif;
  final ValueChanged<int> allerA;

  const Onglets({
    super.key,
    required this.actif,
    required this.allerA,
    required super.child,
  });

  static Onglets? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<Onglets>();

  @override
  bool updateShouldNotify(Onglets ancien) => ancien.actif != actif;
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  StreamSubscription<AppNotification>? _ecoute;
  late final AppLifecycleListener _cycle;

  static const _screens = [
    DemandesListScreen(),
    CatalogueScreen(),
    NotificationsScreen(),
    ProfilScreen(),
  ];

  @override
  void initState() {
    super.initState();
    // Une notification poussée par le serveur s'annonce où que l'on soit
    // dans l'application, pas seulement sur l'onglet Notifications.
    _ecoute = context.read<RealtimeProvider>().notificationsRecues.listen(
      _annoncer,
    );
    // Seulement après une vraie mise en veille : ouvrir le centre de contrôle
    // ne déclenche rien.
    _cycle = AppLifecycleListener(
      onRestart: () => context.read<RealtimeProvider>().reprendre(),
    );
  }

  @override
  void dispose() {
    _ecoute?.cancel();
    _cycle.dispose();
    super.dispose();
  }

  void _annoncer(AppNotification notification) {
    if (!mounted) return;

    final refusee = notification.message.toLowerCase().contains('refus');
    // `width` et `margin` s'excluent : sur écran large on fixe la largeur,
    // sinon on garde la marge qui décolle le message des bords.
    final large = MediaQuery.sizeOf(context).width > largeurLecture + 40;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 5),
          // Avec un bouton, Flutter garde le bandeau à l'écran par défaut : il
          // recouvrait alors les boutons du bas jusqu'à être balayé.
          persist: false,
          width: large ? largeurLecture : null,
          margin: large ? null : const EdgeInsets.fromLTRB(12, 0, 12, 12),
          content: Row(
            children: [
              Icon(
                refusee ? Icons.close : Icons.check,
                size: 20,
                color: Colors.white,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  notification.message,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          action: SnackBarAction(
            label: 'Voir',
            textColor: const Color(0xFF9CCAE0),
            onPressed: () {
              // Une fiche ouverte par-dessus cacherait l'onglet Alertes.
              Navigator.of(context).popUntil((route) => route.isFirst);
              setState(() => _index = 2);
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final nonLues = context.watch<RealtimeProvider>().nonLues;

    return Onglets(
      actif: _index,
      allerA: (i) => setState(() => _index = i),
      child: Scaffold(
        body: IndexedStack(index: _index, children: _screens),
        bottomNavigationBar: _BarreOnglets(
          index: _index,
          nonLues: nonLues,
          onChange: (i) => setState(() => _index = i),
        ),
      ),
    );
  }
}

/// Barre d'onglets : l'onglet ouvert prend l'accent, les autres restent gris.
/// Seules les alertes portent un compteur.
class _BarreOnglets extends StatelessWidget {
  final int index;
  final int nonLues;
  final ValueChanged<int> onChange;

  const _BarreOnglets({
    required this.index,
    required this.nonLues,
    required this.onChange,
  });

  static const _onglets = [
    (Icons.inbox_outlined, Icons.inbox, 'Demandes'),
    (Icons.inventory_2_outlined, Icons.inventory_2, 'Matériel'),
    (Icons.notifications_outlined, Icons.notifications, 'Alertes'),
    (Icons.person_outline, Icons.person, 'Profil'),
  ];

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.trait)),
      ),
      child: SafeArea(
        top: false,
        child: ZoneLecture(
          child: Row(
            children: [
              for (final (i, (icone, pleine, libelle)) in _onglets.indexed)
                Expanded(
                  child: Semantics(
                    selected: i == index,
                    button: true,
                    child: InkWell(
                      onTap: () => onChange(i),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Badge(
                              isLabelVisible: i == 2 && nonLues > 0,
                              backgroundColor: AppColors.non,
                              label: Text(nonLues > 99 ? '99+' : '$nonLues'),
                              child: Icon(
                                i == index ? pleine : icone,
                                size: 23,
                                color: i == index
                                    ? AppColors.encre
                                    : AppColors.texte2,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              libelle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                height: 1.2,
                                fontWeight: i == index
                                    ? FontWeight.w500
                                    : FontWeight.w400,
                                color: i == index
                                    ? AppColors.encre
                                    : AppColors.texte2,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
