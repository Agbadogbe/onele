import { useEffect, useState } from 'react';
import { api } from '../api';
import { useToast } from '../components/Toast';
import Modal from '../components/Modal';
import Avatar from '../components/Avatar';
import Confirmation from '../components/Confirmation';
import Erreur from '../components/Erreur';
import EmptyState from '../components/EmptyState';
import TableSkeleton from '../components/Skeleton';
import { IconPlus } from '../components/Icons';
import { nomComplet, pluriel } from '../format';

const EMPTY_FORM = { nom: '', prenom: '', email: '', telephone: '', role: 'employe', password: '' };
const ROLES = { admin: 'Administrateur', rh: 'RH', employe: 'Employé' };

export default function Utilisateurs() {
  const [users, setUsers] = useState([]);
  const [loading, setLoading] = useState(true);
  const [editing, setEditing] = useState(null); // null | 'new' | user
  const [form, setForm] = useState(EMPTY_FORM);
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState(null);
  const [erreur, setErreur] = useState(false);
  const [aConfirmer, setAConfirmer] = useState(null);
  const notify = useToast();

  function load() {
    api.utilisateurs().then(setUsers).then(() => setErreur(false)).catch(() => setErreur(true)).finally(() => setLoading(false));
  }

  useEffect(load, []);

  function openNew() {
    setForm(EMPTY_FORM);
    setError(null);
    setEditing('new');
  }

  function openEdit(user) {
    setForm({ ...user, password: '' });
    setError(null);
    setEditing(user);
  }

  async function handleSubmit(e) {
    e.preventDefault();
    setSubmitting(true);
    setError(null);
    try {
      if (editing === 'new') {
        await api.createUtilisateur(form);
        notify('Utilisateur créé');
      } else {
        const payload = { ...form };
        if (!payload.password) delete payload.password;
        await api.updateUtilisateur(editing.id, payload);
        notify('Utilisateur mis à jour');
      }
      setEditing(null);
      load();
    } catch (err) {
      setError(err.message);
    } finally {
      setSubmitting(false);
    }
  }

  async function handleDeactivate(user) {
    try {
      await api.deactivateUtilisateur(user.id);
      notify('Utilisateur désactivé');
      load();
    } catch (err) {
      notify(err.message, 'error');
    }
  }

  const actifs = users.filter((u) => u.actif).length;

  return (
    <div className="page">
      <header className="page-tete">
        <div>
          <h1>Utilisateurs</h1>
          <p>
            {loading || erreur
              ? 'Comptes des employés, des RH et des administrateurs'
              : `${pluriel(users.length, 'compte')}, dont ${pluriel(actifs, 'actif')}`}
          </p>
        </div>
        <div className="page-actions">
          <button type="button" className="btn primaire" onClick={openNew}><IconPlus />Nouvel utilisateur</button>
        </div>
      </header>

      {erreur ? (
        <Erreur onReessayer={load}>Les comptes n’ont pas pu être chargés.</Erreur>
      ) : (
        <div className="bloc tableau">
          {loading ? (
            <TableSkeleton rows={7} />
          ) : users.length === 0 ? (
            <EmptyState titre="Aucun utilisateur" texte="Créez un premier compte pour qu’un employé puisse déposer ses demandes." />
          ) : (
            <table>
              <thead>
                <tr>
                  <th>Nom</th>
                  <th>Téléphone</th>
                  <th>Rôle</th>
                  <th>Statut</th>
                  <th className="fin">Actions</th>
                </tr>
              </thead>
              <tbody>
                {users.map((u) => (
                  <tr key={u.id}>
                    <td>
                      <div className="personne">
                        <Avatar prenom={u.prenom} nom={u.nom} />
                        <span>
                          <strong>{nomComplet(u)}</strong>
                          <small>{u.email}</small>
                        </span>
                      </div>
                    </td>
                    <td data-label="Téléphone" className="insecable">{u.telephone || <span className="secondaire">Non renseigné</span>}</td>
                    <td data-label="Rôle">{ROLES[u.role] ?? u.role}</td>
                    <td data-label="Statut">
                      <span className={`statut ${u.actif ? 'ok' : ''}`}>{u.actif ? 'Actif' : 'Désactivé'}</span>
                    </td>
                    <td className="fin">
                      <div className="actions">
                        <button type="button" className="btn sm" aria-label={`Modifier le compte de ${nomComplet(u)}`} onClick={() => openEdit(u)}>Modifier</button>
                        {u.actif && (
                          <button type="button" className="btn sm discret" aria-label={`Désactiver le compte de ${nomComplet(u)}`} onClick={() => setAConfirmer(u)}>Désactiver</button>
                        )}
                      </div>
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          )}
        </div>
      )}

      {aConfirmer && (
        <Confirmation
          titre={`Désactiver le compte de ${nomComplet(aConfirmer)}`}
          texte="Cette personne ne pourra plus se connecter. Ses demandes restent dans l’historique."
          action="Désactiver"
          onConfirmer={() => handleDeactivate(aConfirmer)}
          onClose={() => setAConfirmer(null)}
        />
      )}

      {editing && (
        <Modal
          title={editing === 'new' ? 'Nouvel utilisateur' : `Modifier le compte de ${nomComplet(editing)}`}
          onClose={() => setEditing(null)}
          footer={
            <>
              <button type="button" className="btn" onClick={() => setEditing(null)}>Annuler</button>
              <button type="submit" form="user-form" className="btn primaire" disabled={submitting}>
                {submitting ? 'Enregistrement…' : 'Enregistrer'}
              </button>
            </>
          }
        >
          <form id="user-form" onSubmit={handleSubmit}>
            {error && <Erreur>{error}</Erreur>}

            <div className="champs">
              <label className="champ">
                <span>Prénom</span>
                <input required value={form.prenom} onChange={(e) => setForm({ ...form, prenom: e.target.value })} />
              </label>
              <label className="champ">
                <span>Nom</span>
                <input required value={form.nom} onChange={(e) => setForm({ ...form, nom: e.target.value })} />
              </label>
            </div>
            <label className="champ">
              <span>Email</span>
              <input type="email" required autoComplete="off" value={form.email} onChange={(e) => setForm({ ...form, email: e.target.value })} />
            </label>
            <label className="champ">
              <span>Téléphone <small>facultatif</small></span>
              <input type="tel" value={form.telephone ?? ''} onChange={(e) => setForm({ ...form, telephone: e.target.value })} />
            </label>
            <label className="champ">
              <span>Rôle</span>
              <select value={form.role} onChange={(e) => setForm({ ...form, role: e.target.value })}>
                <option value="employe">Employé : dépose ses demandes</option>
                <option value="rh">RH : traite les demandes</option>
                <option value="admin">Administrateur : accès complet</option>
              </select>
            </label>
            <label className="champ">
              <span>{editing === 'new' ? 'Mot de passe' : 'Nouveau mot de passe'}</span>
              <input
                type="password"
                autoComplete="new-password"
                required={editing === 'new'}
                value={form.password}
                onChange={(e) => setForm({ ...form, password: e.target.value })}
              />
              <small>{editing === 'new' ? '8 caractères au minimum' : 'Laissez vide pour garder l’actuel'}</small>
            </label>
          </form>
        </Modal>
      )}
    </div>
  );
}
