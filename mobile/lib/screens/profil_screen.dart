import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/activite.dart';
import '../services/api_client.dart';
import '../services/auth_provider.dart';
import '../services/onele_api.dart';
import '../services/realtime_provider.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../widgets/common.dart';
import '../widgets/rythme.dart';
import 'appareils_screen.dart';
import 'modifier_profil_screen.dart';
import 'mot_de_passe_screen.dart';

/// Le compte, vu par son titulaire : qui je suis, ce que j'ai déposé,
/// ce que je peux régler.
class ProfilScreen extends StatefulWidget {
  const ProfilScreen({super.key});

  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  final _api = OneleApi();
  MonActivite? _activite;
  final _ecoutes = <StreamSubscription<void>>[];

  @override
  void initState() {
    super.initState();
    _charger();

    // Les totaux suivent les demandes déposées, annulées ou traitées ailleurs.
    final tempsReel = context.read<RealtimeProvider>();
    _ecoutes.addAll([
      tempsReel.reprises.listen((_) => _charger()),
      tempsReel.demandesTraitees.listen((_) => _charger()),
    ]);
  }

  @override
  void dispose() {
    for (final ecoute in _ecoutes) {
      ecoute.cancel();
    }
    super.dispose();
  }

  Future<void> _charger() async {
    try {
      final activite = await _api.monActivite();
      if (mounted) setState(() => _activite = activite);
    } catch (_) {
      // Le bloc d'activité se tait : le reste de l'écran reste utilisable.
    }
  }

  Future<void> _deconnecter() async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Se déconnecter ?'),
        content: const Text(
          'Vos demandes restent enregistrées. Il faudra vous reconnecter '
          'pour les consulter depuis cet appareil.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.non),
            child: const Text('Se déconnecter'),
          ),
        ],
      ),
    );

    if (confirme == true && mounted) {
      await context.read<AuthProvider>().logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final tempsReel = context.watch<RealtimeProvider>();
    final user = auth.user;
    final marge = margeLaterale(context);
    final activite = _activite;

    return Scaffold(
      body: Column(
        children: [
          const EnTete(titre: 'Profil'),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _charger,
              color: AppColors.encre,
              child: ListView(
                padding: EdgeInsets.fromLTRB(marge, 4, marge, 32),
                children: [
                  Row(
                    children: [
                      Avatar(
                        prenom: user?.prenom ?? '',
                        nom: user?.nom ?? '',
                        taille: 52,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${user?.prenom ?? ''} ${user?.nom ?? ''}'.trim(),
                              style: AppText.section.copyWith(fontSize: 18),
                            ),
                            Text(
                              roleLabel(user?.role ?? 'employe'),
                              style: AppText.petit,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  if (activite != null) ...[
                    const TitreSection('Mon activité'),
                    Bloc(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          LigneValeur(
                            premiere: true,
                            libelle: 'Demandes déposées',
                            valeur: '${activite.total}',
                          ),
                          LigneValeur(
                            libelle: 'En attente',
                            valeur: '${activite.statut('en_attente')}',
                          ),
                          LigneValeur(
                            libelle: 'Congés validés en ${DateTime.now().year}',
                            valeur: pluriel(activite.joursCongesPris, 'jour'),
                          ),
                          if (activite.activiteMensuelle.isNotEmpty) ...[
                            const Divider(indent: 14, endIndent: 14),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                14,
                                12,
                                14,
                                14,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    'Demandes par mois',
                                    style: AppText.corps.copyWith(
                                      color: AppColors.texte2,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  RythmeMensuel(
                                    points: activite.activiteMensuelle,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],

                  const TitreSection('Mon compte'),
                  Bloc(
                    child: Column(
                      children: [
                        LigneReglage(
                          premiere: true,
                          icone: Icons.badge_outlined,
                          libelle: 'Mes informations',
                          valeur: user?.email,
                          onTap: () => _ouvrir(const ModifierProfilScreen()),
                        ),
                        LigneReglage(
                          icone: Icons.lock_outline,
                          libelle: 'Mot de passe',
                          onTap: () => _ouvrir(const MotDePasseScreen()),
                        ),
                        LigneReglage(
                          icone: Icons.devices_outlined,
                          libelle: 'Appareils connectés',
                          onTap: () => _ouvrir(const AppareilsScreen()),
                        ),
                        LigneReglage(
                          icone: Icons.notifications_outlined,
                          libelle: 'Alertes en direct',
                          valeur: !tempsReel.alertesActives
                              ? 'Coupées'
                              : tempsReel.connecte
                              ? 'Connecté'
                              : 'Reconnexion en cours…',
                          fin: Switch(
                            value: tempsReel.alertesActives,
                            activeThumbColor: Colors.white,
                            activeTrackColor: AppColors.encre,
                            onChanged: tempsReel.definirAlertes,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const TitreSection('Application'),
                  Bloc(
                    child: Column(
                      children: [
                        const LigneValeur(
                          premiere: true,
                          libelle: 'Version',
                          valeur: '1.0.0',
                        ),
                        LigneValeur(libelle: 'Serveur', valeur: hoteServeur),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),
                  OutlinedButton(
                    onPressed: _deconnecter,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.non,
                      side: const BorderSide(color: AppColors.non),
                    ),
                    child: const Text('Se déconnecter'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _ouvrir(Widget ecran) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ecran));
    if (mounted) await _charger();
  }
}
