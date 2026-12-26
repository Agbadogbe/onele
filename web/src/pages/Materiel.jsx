import { useEffect, useState } from 'react';
import { api } from '../api';
import { useToast } from '../components/Toast';
import Modal from '../components/Modal';
import Confirmation from '../components/Confirmation';
import Erreur from '../components/Erreur';
import EmptyState from '../components/EmptyState';
import TableSkeleton from '../components/Skeleton';
import { IconPlus } from '../components/Icons';
import { pluriel } from '../format';

const EMPTY_FORM = { nom: '', categorie: '', description: '', quantite_disponible: 0 };

/** Seuil bas arbitraire : à 3 unités ou moins, on signale le stock. */
function niveauStock(quantite) {
  if (quantite === 0) return 'non';
  if (quantite <= 3) return 'attente';
  return '';
}

export default function Materiel() {
  const [items, setItems] = useState([]);
  const [loading, setLoading] = useState(true);
  const [editing, setEditing] = useState(null); // null | 'new' | item
  const [form, setForm] = useState(EMPTY_FORM);
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState(null);
  const [erreur, setErreur] = useState(false);
  const [aConfirmer, setAConfirmer] = useState(null);
  const notify = useToast();

  function load() {
    api.materiels().then(setItems).then(() => setErreur(false)).catch(() => setErreur(true)).finally(() => setLoading(false));
  }

  useEffect(load, []);

  function openNew() {
    setForm(EMPTY_FORM);
    setError(null);
    setEditing('new');
  }

  function openEdit(item) {
    setForm(item);
    setError(null);
    setEditing(item);
  }

  async function handleSubmit(e) {
    e.preventDefault();
    setSubmitting(true);
    setError(null);
    try {
      const payload = { ...form, quantite_disponible: Number(form.quantite_disponible) };
      if (editing === 'new') {
        await api.createMateriel(payload);
        notify('Matériel ajouté');
      } else {
        await api.updateMateriel(editing.id, payload);
        notify('Matériel mis à jour');
      }
      setEditing(null);
      load();
    } catch (err) {
      setError(err.message);
    } finally {
      setSubmitting(false);
    }
  }

  async function handleDelete(item) {
    try {
      await api.deleteMateriel(item.id);
      notify('Matériel supprimé');
      load();
    } catch (err) {
      notify(err.message, 'error');
    }
  }

  const epuises = items.filter((m) => m.quantite_disponible === 0).length;

  return (
    <div className="page">
      <header className="page-tete">
        <div>
          <h1>Matériel</h1>
          <p>
            {loading || erreur ? 'Inventaire proposé aux employés' : (
              <>{pluriel(items.length, 'référence')}{epuises > 0 && `, dont ${pluriel(epuises, 'épuisée')}`}</>
            )}
          </p>
        </div>
        <div className="page-actions">
          <button type="button" className="btn primaire" onClick={openNew}><IconPlus />Ajouter un matériel</button>
        </div>
      </header>

      {erreur ? (
        <Erreur onReessayer={load}>L’inventaire n’a pas pu être chargé.</Erreur>
      ) : (
        <div className="bloc tableau">
          {loading ? (
            <TableSkeleton rows={8} />
          ) : items.length === 0 ? (
            <EmptyState titre="Inventaire vide" texte="Ajoutez du matériel pour que les employés puissent le demander." />
          ) : (
            <table>
              <thead>
                <tr>
                  <th>Matériel</th>
                  <th>Catégorie</th>
                  <th className="nombre">En stock</th>
                  <th>État</th>
                  <th className="fin">Actions</th>
                </tr>
              </thead>
              <tbody>
                {items.map((m) => {
                  const niveau = niveauStock(m.quantite_disponible);
                  return (
                    <tr key={m.id}>
                      <td>
                        <strong>{m.nom}</strong>
                        {m.description && <small>{m.description}</small>}
                      </td>
                      <td data-label="Catégorie">{m.categorie || <span className="secondaire">Non classé</span>}</td>
                      <td data-label="En stock" className="nombre">{m.quantite_disponible}</td>
                      <td data-label="État">
                        <span className={`statut ${niveau || 'ok'}`}>
                          {niveau === 'non' ? 'Épuisé' : niveau === 'attente' ? 'Stock bas' : 'Disponible'}
                        </span>
                      </td>
                      <td className="fin">
                        <div className="actions">
                          <button type="button" className="btn sm" aria-label={`Modifier ${m.nom}`} onClick={() => openEdit(m)}>Modifier</button>
                          <button type="button" className="btn sm discret" aria-label={`Supprimer ${m.nom}`} onClick={() => setAConfirmer(m)}>Supprimer</button>
                        </div>
                      </td>
                    </tr>
                  );
                })}
              </tbody>
            </table>
          )}
        </div>
      )}

      {aConfirmer && (
        <Confirmation
          titre={`Supprimer « ${aConfirmer.nom} »`}
          texte="Cette référence disparaîtra du catalogue proposé aux employés."
          action="Supprimer"
          onConfirmer={() => handleDelete(aConfirmer)}
          onClose={() => setAConfirmer(null)}
        />
      )}

      {editing && (
        <Modal
          title={editing === 'new' ? 'Nouveau matériel' : `Modifier « ${editing.nom} »`}
          onClose={() => setEditing(null)}
          footer={
            <>
              <button type="button" className="btn" onClick={() => setEditing(null)}>Annuler</button>
              <button type="submit" form="materiel-form" className="btn primaire" disabled={submitting}>
                {submitting ? 'Enregistrement…' : 'Enregistrer'}
              </button>
            </>
          }
        >
          <form id="materiel-form" onSubmit={handleSubmit}>
            {error && <Erreur>{error}</Erreur>}

            <label className="champ">
              <span>Nom</span>
              <input required value={form.nom} onChange={(e) => setForm({ ...form, nom: e.target.value })} />
            </label>
            <label className="champ">
              <span>Catégorie <small>facultatif</small></span>
              <input value={form.categorie ?? ''} onChange={(e) => setForm({ ...form, categorie: e.target.value })} />
            </label>
            <label className="champ">
              <span>Description <small>facultatif</small></span>
              <textarea rows={2} value={form.description ?? ''} onChange={(e) => setForm({ ...form, description: e.target.value })} />
            </label>
            <label className="champ court">
              <span>Quantité disponible</span>
              <input
                type="number"
                min="0"
                required
                value={form.quantite_disponible}
                onChange={(e) => setForm({ ...form, quantite_disponible: e.target.value })}
              />
            </label>
          </form>
        </Modal>
      )}
    </div>
  );
}
