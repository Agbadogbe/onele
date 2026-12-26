import 'package:flutter/material.dart';

import '../models/activite.dart';
import '../theme/app_theme.dart';
import '../utils/dates.dart';

/// Demandes déposées sur les six derniers mois. Une seule série, donc pas de
/// légende : le titre au-dessus dit ce qui est mesuré, et chaque colonne porte
/// sa valeur puisqu'il n'y en a que six.
class RythmeMensuel extends StatelessWidget {
  final List<PointMensuel> points;

  const RythmeMensuel({super.key, required this.points});

  @override
  Widget build(BuildContext context) {
    final maxi = points.fold<int>(1, (m, p) => p.total > m ? p.total : m);

    return Semantics(
      label: points
          .map((p) => '${moisCourt(p.mois)} : ${pluriel(p.total, 'demande')}')
          .join(', '),
      child: ExcludeSemantics(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final p in points)
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (p.total > 0) Text('${p.total}', style: AppText.petit),
                    const SizedBox(height: 4),
                    Container(
                      width: 24,
                      height: p.total == 0 ? 1 : 72 * p.total / maxi,
                      decoration: BoxDecoration(
                        color: p.total == 0
                            ? AppColors.traitFort
                            : AppColors.encre,
                        borderRadius: p.total == 0
                            ? null
                            : const BorderRadius.vertical(
                                top: Radius.circular(4),
                              ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(moisCourt(p.mois), style: AppText.discret),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
