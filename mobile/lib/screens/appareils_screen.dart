import 'package:flutter/material.dart';

import '../models/session.dart';
import '../services/onele_api.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';
import '../widgets/common.dart';

/// Les sessions ouvertes sur le compte. Un appareil perdu se ferme d'ici,
/// sans changer de mot de passe.
class AppareilsScreen extends StatefulWidget {
  const AppareilsScreen({super.key});

  @override
  State<AppareilsScreen> createState() => _AppareilsScreenState();
}

class _AppareilsScreenState extends State<AppareilsScreen> {
  final _api = OneleApi();
  List<SessionOuverte>? _sessions;
  String? _erreur;

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    try {
      final liste = await _api.sessions();
      if (mounted) {
        setState(() {
          _sessions = liste;
          _erreur = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _erreur = e.toString());
    }
  }

  Future<void> _fermer(SessionOuverte session) async {
    final confirme = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Fermer cette session ?'),
        content: Text(
          '${session.libelle} devra se reconnecter pour accéder au compte.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.non),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
    if (confirme != true) return;

    try {
      await _api.revoquerSession(session.id);
      await _charger();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final marge = margeLaterale(context);
    final sessions = _sessions;

    return Scaffold(
      appBar: AppBar(title: const Text('Appareils connectés')),
      body: RefreshIndicator(
        onRefresh: _charger,
        color: AppColors.encre,
        child: ListView(
          padding: EdgeInsets.fromLTRB(marge, 8, marge, 34),
          children: [
            ZoneLecture(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_erreur != null) ...[
                    ErrorBanner(message: _erreur!),
                    const SizedBox(height: 18),
                  ],
                  const Text(
                    'Chaque connexion, mobile ou web, ouvre une session. Fermez celles que vous ne reconnaissez pas.',
                    style: AppText.petit,
                  ),
                  const SizedBox(height: 16),
                  if (sessions == null)
                    if (_erreur == null)
                      const Squelette(lignes: 2)
                    else
                      const SizedBox()
                  else
                    Bloc(
                      child: Column(
                        children: [
                          for (final (i, session) in sessions.indexed)
                            LigneReglage(
                              premiere: i == 0,
                              icone: session.libelle.contains('web')
                                  ? Icons.language
                                  : Icons.smartphone_outlined,
                              libelle: session.libelle,
                              valeur: session.actuelle
                                  ? 'Cet appareil'
                                  : _quand(session),
                              fin: session.actuelle
                                  ? null
                                  : TextButton(
                                      onPressed: () => _fermer(session),
                                      style: TextButton.styleFrom(
                                        foregroundColor: AppColors.non,
                                      ),
                                      child: const Text('Fermer'),
                                    ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _quand(SessionOuverte session) {
    final date = session.derniereUtilisation ?? session.creeeLe;
    return date == null ? 'Jamais utilisée' : 'Active ${ilYA(date)}';
  }
}
