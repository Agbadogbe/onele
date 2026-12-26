import { useEffect, useRef, useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import { api } from '../api';
import { useRealtimeEvent } from '../context/RealtimeContext';
import { useToast } from '../components/Toast';
import Modal from '../components/Modal';
import StatusBadge from '../components/StatusBadge';
import TypeChip from '../components/TypeChip';
import Erreur from '../components/Erreur';
import Jour from '../components/Jour';
import EmptyState from '../components/EmptyState';
import TableSkeleton from '../components/Skeleton';
import { detailDemande, formatPeriode, nomComplet, pluriel } from '../format';

const TABS = [
  { key: 'toutes', label: 'Toutes' },
  { key: 'en_attente', label: 'En attente' },
  { key: 'conge', label: 'Congés' },
  { key: 'permission', label: 'Permissions' },
  { key: 'materiel', label: 'Matériel' },
];

const TYPE_LABELS = { conge: 'Congé', permission: 'Permission', materiel: 'Matériel' };

/** Une demande poussée en direct n'est insérée que si l'onglet courant la montre. */
function correspondAuFiltre(demande, tab) {
  if (tab === 'toutes') return true;
  if (tab === 'en_attente') return demande.statut === 'en_attente';
  return demande.type === tab;
}

export default function Demandes() {
  // Le filtre vit dans l'adresse : un lien du tableau de bord ouvre la bonne liste.
  const [recherche, setRecherche] = useSearchParams();
  const filtre = recherche.get('filtre');
  const tab = TABS.some((t) => t.key === filtre) ? filtre : 'toutes';

  const [demandes, setDemandes] = useState([]);
  const [erreur, setErreur] = useState(false);
  const [echec, setEchec] = useState(null);
  const [loading, setLoading] = useState(true);
  const [decision, setDecision] = useState(null); // { demande, statut }
  const [commentaire, setCommentaire] = useState('');
  const [submitting, setSubmitting] = useState(false);
  const [recentes, setRecentes] = useState(() => new Set());
  const minuteries = useRef([]);
  const notify = useToast();

  /** Souligne brièvement une ligne qui vient de bouger, pour que l'œil la suive. */
  function signaler(id) {
    setRecentes((precedentes) => new Set(precedentes).add(id));
    const minuterie = setTimeout(
      () => setRecentes((precedentes) => {
        const suite = new Set(precedentes);
        suite.delete(id);
        return suite;
      }),
      2600,
    );
    minuteries.current.push(minuterie);
  }

  useEffect(() => () => minuteries.current.forEach(clearTimeout), []);

  // Une demande déposée depuis le mobile apparaît en tête, sans rechargement.
  useRealtimeEvent('demande.deposee', ({ demande }) => {
    if (!correspondAuFiltre(demande, tab)) return;
    setDemandes((liste) =>
      liste.some((d) => d.id === demande.id) ? liste : [demande, ...liste],
    );
    signaler(demande.id);
  });

  // Verdict rendu ici ou par un autre poste RH : la ligne se met à jour en place,
  // ou quitte la liste si l'onglet ne montre que les demandes en attente.
  function remplacer(demande) {
    setDemandes((liste) => {
      if (!liste.some((d) => d.id === demande.id)) return liste;
      if (!correspondAuFiltre(demande, tab)) return liste.filter((d) => d.id !== demande.id);
      return liste.map((d) => (d.id === demande.id ? demande : d));
    });
    signaler(demande.id);
  }

  useRealtimeEvent('demande.traitee', ({ demande }) => remplacer(demande));

  const [essai, setEssai] = useState(0);

  useEffect(() => {
    // Une réponse arrivée après un changement de filtre ne doit pas écraser la bonne.
    let perimee = false;
    setLoading(true);
    setErreur(false);
    const params = tab === 'toutes' ? {} : tab === 'en_attente' ? { statut: tab } : { type: tab };
    api.demandes(params)
      .then((liste) => !perimee && setDemandes(liste))
      .catch(() => !perimee && setErreur(true))
      .finally(() => !perimee && setLoading(false));
    return () => {
      perimee = true;
    };
  }, [tab, essai]);

  function openDecision(demande, statut) {
    setCommentaire('');
    setEchec(null);
    setDecision({ demande, statut });
  }

  async function confirmDecision() {
    setSubmitting(true);
    setEchec(null);
    try {
      const traitee = await api.updateDemandeStatut(decision.demande.id, {
        statut: decision.statut,
        commentaire: commentaire || undefined,
      });
      notify(decision.statut === 'validee' ? 'Demande validée' : 'Demande refusée');
      setDecision(null);
      // La réponse suffit à mettre la ligne à jour, même si le temps réel est
      // coupé ; l'évènement `demande.traitee` préviendra les autres postes.
      remplacer(traitee);
    } catch (err) {
      setEchec(err.message);
    } finally {
      setSubmitting(false);
    }
  }

  const valide = decision?.statut === 'validee';
  const enAttente = demandes.filter((d) => d.statut === 'en_attente').length;

  return (
    <div className="page">
      <header className="page-tete">
        <div>
          <h1>Demandes</h1>
          <p>
            {loading || erreur || enAttente === 0
              ? 'Congés, permissions et matériel demandés par les employés'
              : `${pluriel(enAttente, 'demande')} en attente de décision`}
          </p>
        </div>
      </header>

      <div className="filtres" role="group" aria-label="Filtrer les demandes">
        {TABS.map((t) => (
          <button
            type="button"
            key={t.key}
            aria-pressed={tab === t.key}
            onClick={() => setRecherche(t.key === 'toutes' ? {} : { filtre: t.key }, { replace: true })}
          >
            {t.label}
            {tab === t.key && !loading && !erreur && <span>{demandes.length}</span>}
          </button>
        ))}
      </div>

      {erreur ? (
        <Erreur onReessayer={() => setEssai((n) => n + 1)}>Les demandes n’ont pas pu être chargées.</Erreur>
      ) : (
        <div className="bloc tableau">
          {loading ? (
            <TableSkeleton rows={8} />
          ) : demandes.length === 0 ? (
            <EmptyState
              titre="Aucune demande ici"
              texte="Changez de filtre, ou attendez qu’un employé en dépose une depuis l’application mobile."
            />
          ) : (
            <table>
              <thead>
                <tr>
                  <th>Employé</th>
                  <th>Type</th>
                  <th>Période</th>
                  <th>Détail</th>
                  <th>Statut</th>
                  <th className="fin">Décision</th>
                </tr>
              </thead>
              <tbody>
                {demandes.map((d) => (
                  <tr key={d.id} className={recentes.has(d.id) ? 'recente' : undefined}>
                    <td>
                      <strong>{nomComplet(d.utilisateur)}</strong>
                      <small>n° {d.id}</small>
                    </td>
                    <td data-label="Type"><TypeChip type={d.type} /></td>
                    <td data-label="Période" className="insecable">{formatPeriode(d.date_debut, d.date_fin)}</td>
                    <td data-label="Détail" className="detail">{detailDemande(d)}</td>
                    <td data-label="Statut"><StatusBadge statut={d.statut} /></td>
                    <td className="fin">
                      {d.statut === 'en_attente' ? (
                        <div className="actions">
                          <button
                            type="button"
                            className="btn sm"
                            aria-label={`Valider la demande n° ${d.id} de ${nomComplet(d.utilisateur)}`}
                            onClick={() => openDecision(d, 'validee')}
                          >
                            Valider
                          </button>
                          <button
                            type="button"
                            className="btn sm discret"
                            aria-label={`Refuser la demande n° ${d.id} de ${nomComplet(d.utilisateur)}`}
                            onClick={() => openDecision(d, 'refusee')}
                          >
                            Refuser
                          </button>
                        </div>
                      ) : (
                        d.validateur && <span className="secondaire">par {nomComplet(d.validateur)}</span>
                      )}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
        </div>
      )}

      {decision && (
        <Modal
          title={valide ? 'Valider la demande' : 'Refuser la demande'}
          onClose={() => setDecision(null)}
          footer={
            <>
              <button type="button" className="btn" onClick={() => setDecision(null)}>Annuler</button>
              <button
                type="button"
                className={`btn ${valide ? 'primaire' : 'danger'}`}
                onClick={confirmDecision}
                disabled={submitting}
              >
                {submitting ? 'Envoi…' : valide ? 'Valider' : 'Refuser'}
              </button>
            </>
          }
        >
          {echec && <Erreur>{echec}</Erreur>}

          <div className="resume">
            <Jour iso={decision.demande.date_debut} />
            <div>
              <strong>{nomComplet(decision.demande.utilisateur)}</strong>
              <span>
                {TYPE_LABELS[decision.demande.type] ?? decision.demande.type},{' '}
                {formatPeriode(decision.demande.date_debut, decision.demande.date_fin)}
              </span>
              <span>{detailDemande(decision.demande)}</span>
            </div>
          </div>

          <label className="champ">
            <span>{valide ? 'Commentaire' : 'Motif du refus'} <small>facultatif</small></span>
            <textarea rows={3} value={commentaire} onChange={(e) => setCommentaire(e.target.value)} />
            <small>L’employé le lira dans la notification.</small>
          </label>
        </Modal>
      )}
    </div>
  );
}
