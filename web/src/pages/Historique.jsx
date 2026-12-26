import { useEffect, useState } from 'react';
import { api } from '../api';
import EmptyState from '../components/EmptyState';
import Erreur from '../components/Erreur';
import TableSkeleton from '../components/Skeleton';
import { capitaliser, nomComplet, pluriel } from '../format';

const ACTIONS = {
  creation: ['a déposé la demande', 'Déposée', ''],
  validee: ['a validé la demande', 'Validée', 'ok'],
  refusee: ['a refusé la demande', 'Refusée', 'non'],
};

const TYPE_LABELS = { conge: 'congé', permission: 'permission', materiel: 'matériel' };

/** Regroupe le journal par jour, du plus récent au plus ancien. */
function grouperParJour(entries) {
  const groupes = new Map();
  for (const entry of entries) {
    const date = new Date(entry.date_action);
    const cle = date.toDateString();
    if (!groupes.has(cle)) groupes.set(cle, { date, items: [] });
    groupes.get(cle).items.push(entry);
  }
  return [...groupes.values()];
}

function libelleJour(date) {
  const aujourdhui = new Date();
  const hier = new Date(aujourdhui);
  hier.setDate(hier.getDate() - 1);

  if (date.toDateString() === aujourdhui.toDateString()) return "Aujourd'hui";
  if (date.toDateString() === hier.toDateString()) return 'Hier';
  return capitaliser(date.toLocaleDateString('fr-FR', { weekday: 'long', day: 'numeric', month: 'long' }).replace(/ 1 /, ' 1er '));
}

export default function Historique() {
  const [entries, setEntries] = useState([]);
  const [loading, setLoading] = useState(true);
  const [erreur, setErreur] = useState(false);

  function load() {
    api.historiques()
      .then((liste) => {
        setEntries(liste);
        setErreur(false);
      })
      .catch(() => setErreur(true))
      .finally(() => setLoading(false));
  }

  useEffect(load, []);

  const jours = grouperParJour(entries);

  return (
    <div className="page">
      <header className="page-tete">
        <div>
          <h1>Historique</h1>
          <p>
            {loading || erreur ? 'Journal des dépôts et des décisions' : `${pluriel(entries.length, 'action')} sur les demandes, de la plus récente à la plus ancienne`}
          </p>
        </div>
      </header>

      {erreur ? (
        <Erreur onReessayer={load}>Le journal n’a pas pu être chargé.</Erreur>
      ) : (
        <div className="bloc">
          {loading ? (
            <TableSkeleton rows={8} />
          ) : entries.length === 0 ? (
            <EmptyState titre="Journal vide" texte="Chaque dépôt, validation ou refus sera consigné ici." />
          ) : (
            jours.map(({ date, items }) => (
              <section className="registre" key={date.toISOString()}>
                <h2>{libelleJour(date)}</h2>
                <ol>
                  {items.map((h) => {
                    const [texte, etat, ton] = ACTIONS[h.action] ?? [h.action, '', ''];
                    return (
                      <li key={h.id}>
                        <time dateTime={h.date_action}>
                          {new Date(h.date_action).toLocaleTimeString('fr-FR', { hour: '2-digit', minute: '2-digit' })}
                        </time>
                        <div>
                          <p>
                            <strong>{nomComplet(h.acteur) || 'Système'}</strong> {texte} n° {h.demande_id}{' '}
                            <span className="secondaire">{TYPE_LABELS[h.demande_type] ?? h.demande_type}</span>
                          </p>
                          {h.commentaire && <p className="registre-note">{h.commentaire}</p>}
                        </div>
                        {etat && <span className={`statut ${ton}`}>{etat}</span>}
                      </li>
                    );
                  })}
                </ol>
              </section>
            ))
          )}
        </div>
      )}
    </div>
  );
}
