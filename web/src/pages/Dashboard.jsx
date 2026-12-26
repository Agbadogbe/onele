import { useCallback, useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { api } from '../api';
import { useRealtimeEvent } from '../context/RealtimeContext';
import {
  aujourdhui, detailDemande, ecartJours, echeance, jourMois, lireJour, nomComplet, pluriel,
} from '../format';
import Bars from '../components/Bars';
import Erreur from '../components/Erreur';
import EmptyState from '../components/EmptyState';
import Jour from '../components/Jour';
import Planning from '../components/Planning';
import TableSkeleton from '../components/Skeleton';

const TYPES = { conge: 'Congé', permission: 'Permission', materiel: 'Matériel' };

const ACTIONS = {
  creation: 'a déposé la demande',
  validee: 'a validé la demande',
  refusee: 'a refusé la demande',
};

const A_TRAITER_VISIBLES = 6;

/** L'heure pour aujourd'hui, la date pour le reste. */
function moment(iso) {
  const date = new Date(iso);
  if (date.toDateString() === new Date().toDateString()) {
    return date.toLocaleTimeString('fr-FR', { hour: '2-digit', minute: '2-digit' });
  }
  return jourMois(date);
}

/** Un délai se lit en minutes sous l'heure, en jours au-delà de deux. */
function delai(heures) {
  if (heures == null) return 'Pas encore de décision';
  if (heures < 1) return `${Math.round(heures * 60)} min`;
  if (heures < 48) return `${Math.round(heures)} h`;
  return pluriel(Math.round(heures / 24), 'jour');
}

export default function Dashboard() {
  const [stats, setStats] = useState(null);
  const [activite, setActivite] = useState([]);
  const [demandes, setDemandes] = useState(null);
  const [erreur, setErreur] = useState(false);

  const charger = useCallback(() => {
    Promise.all([api.dashboard(), api.historiques(), api.demandes()])
      .then(([chiffres, journal, liste]) => {
        setStats(chiffres);
        setActivite(journal.slice(0, 7));
        setDemandes(liste);
        setErreur(false);
      })
      .catch(() => setErreur(true));
  }, []);

  useEffect(charger, [charger]);

  // Les chiffres sont des agrégats : on les redemande plutôt que de les rejouer
  // côté client.
  useRealtimeEvent('demande.deposee', charger);
  useRealtimeEvent('demande.traitee', charger);

  // Les plus proches d'abord : ce sont elles qui pressent.
  const aTraiter = (demandes ?? [])
    .filter((d) => d.statut === 'en_attente')
    .toSorted((a, b) => a.date_debut.localeCompare(b.date_debut));
  const total = stats?.demandes_en_attente ?? aTraiter.length;

  return (
    <div className="page">
      <header className="page-tete">
        <div>
          <h1>Tableau de bord</h1>
          <p>{new Date().toLocaleDateString('fr-FR', { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric' }).replace(/ 1 /, ' 1er ')}</p>
        </div>
        <div className="page-actions">
          <Link className="btn" to="/historique">Voir le journal</Link>
          <Link className="btn primaire" to="/demandes?filtre=en_attente">Traiter les demandes</Link>
        </div>
      </header>

      {erreur && <Erreur onReessayer={charger}>Le tableau de bord n’a pas pu être chargé.</Erreur>}

      <div className="deux-colonnes">
        <section className="bloc">
          <div className="bloc-tete">
            <h2>À traiter</h2>
            {stats && <span className="secondaire">{pluriel(total, 'demande')}, par date de début</span>}
          </div>
          {!demandes ? (!erreur && <TableSkeleton rows={A_TRAITER_VISIBLES} />) : aTraiter.length === 0 ? (
            <EmptyState titre="Aucune demande en attente" texte="Les prochains dépôts s’afficheront ici sans recharger la page." />
          ) : (
            <ul className="file">
              {aTraiter.slice(0, A_TRAITER_VISIBLES).map((d) => (
                <li key={d.id}>
                  <Link to="/demandes?filtre=en_attente">
                    <Jour iso={d.date_debut} />
                    <span className="file-qui">
                      <strong>{nomComplet(d.utilisateur)}</strong>
                      <span>{TYPES[d.type] ?? d.type} · {detailDemande(d)}</span>
                    </span>
                    <span className={`file-quand ${ecartJours(aujourdhui(), lireJour(d.date_debut)) <= 3 ? 'presse' : ''}`}>
                      {echeance(d.date_debut)}
                    </span>
                  </Link>
                </li>
              ))}
              {total > A_TRAITER_VISIBLES && (
                <li className="file-suite">
                  <Link to="/demandes?filtre=en_attente">
                    {pluriel(total - A_TRAITER_VISIBLES, 'autre demande', 'autres demandes')}
                  </Link>
                </li>
              )}
            </ul>
          )}
        </section>

        <section className="bloc">
          <div className="bloc-tete"><h2>En chiffres</h2></div>
          {stats && (
            <dl className="chiffres">
              <div>
                <dt>Taux de validation</dt>
                <dd>{stats.taux_validation == null ? 'Pas encore de décision' : `${stats.taux_validation} %`}</dd>
              </div>
              <div>
                <dt>Délai moyen de réponse</dt>
                <dd>{delai(stats.delai_moyen_heures)}</dd>
              </div>
              <div>
                <dt>Employés actifs</dt>
                <dd>{stats.employes_actifs}</dd>
              </div>
              <div>
                <dt>Matériel disponible</dt>
                <dd>{pluriel(stats.materiel_disponible, 'unité')}</dd>
              </div>
              <div className="chiffres-total">
                <dt>Demandes déposées</dt>
                <dd>{stats.demandes_total}</dd>
              </div>
              {[['conge', 'Congés'], ['permission', 'Permissions'], ['materiel', 'Matériel']].map(([cle, label]) => (
                <div className="chiffres-detail" key={cle}>
                  <dt>{label}</dt>
                  <dd>{stats.demandes_par_type?.[cle] ?? 0}</dd>
                </div>
              ))}
            </dl>
          )}
        </section>
      </div>

      {demandes && <Planning demandes={demandes} />}

      <div className="deux-colonnes">
        <section className="bloc">
          <div className="bloc-tete">
            <h2>Rythme des demandes</h2>
            <span className="secondaire">12 dernières semaines</span>
          </div>
          {stats && <Bars semaines={stats.activite_hebdomadaire} />}
        </section>

        <section className="bloc">
          <div className="bloc-tete">
            <h2>Qui demande le plus</h2>
          </div>
          {stats && (stats.top_demandeurs.length === 0 ? (
            <EmptyState titre="Aucune demande" texte="Le classement se remplira avec les dépôts." />
          ) : (
            <ol className="classement">
              {stats.top_demandeurs.map((p) => (
                <li key={p.id}>
                  <span>{nomComplet(p)}</span>
                  <i style={{ '--part': p.total / stats.top_demandeurs[0].total }} />
                  <b>{p.total}</b>
                </li>
              ))}
            </ol>
          ))}
        </section>
      </div>

      <div className="deux-colonnes">
        <section className="bloc">
          <div className="bloc-tete">
            <h2>Activité récente</h2>
            <Link to="/historique">Tout voir</Link>
          </div>
          {activite.length === 0 ? (stats && (
            <EmptyState titre="Rien pour l’instant" texte="Chaque dépôt et chaque décision s’inscrira ici." />
          )) : (
            <ul className="journal">
              {activite.map((h) => (
                <li key={h.id}>
                  <time dateTime={h.date_action}>{moment(h.date_action)}</time>
                  <span>
                    <strong>{nomComplet(h.acteur) || 'Système'}</strong> {ACTIONS[h.action] ?? h.action}{' '}
                    <span className="secondaire">n° {h.demande_id}</span>
                  </span>
                </li>
              ))}
            </ul>
          )}
        </section>

        <section className="bloc">
          <div className="bloc-tete">
            <h2>Stock à surveiller</h2>
            <Link to="/materiel">Inventaire</Link>
          </div>
          {stats && (stats.materiel_alertes.length === 0 ? (
            <EmptyState titre="Aucun stock bas" texte="Toutes les références ont plus de 3 unités." />
          ) : (
            <ul className="stocks">
              {stats.materiel_alertes.map((m) => (
                <li key={m.id}>
                  <span>{m.nom}<small>{m.categorie}</small></span>
                  <span className={`statut ${m.quantite_disponible === 0 ? 'non' : 'attente'}`}>
                    {m.quantite_disponible === 0 ? 'Épuisé' : pluriel(m.quantite_disponible, 'restant')}
                  </span>
                </li>
              ))}
            </ul>
          ))}
        </section>
      </div>
    </div>
  );
}
