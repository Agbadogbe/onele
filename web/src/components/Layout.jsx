import { useEffect, useState } from 'react';
import { NavLink, Outlet } from 'react-router-dom';
import { api } from '../api';
import { useAuth } from '../context/AuthContext';
import { useRealtime, useRealtimeEvent } from '../context/RealtimeContext';
import { nomComplet } from '../format';
import { useToast } from './Toast';
import Avatar from './Avatar';
import Mark from './Mark';
import {
  IconDashboard,
  IconInbox,
  IconUsers,
  IconBox,
  IconHistory,
  IconLogout,
} from './Icons';

const LINKS = [
  { to: '/', label: 'Tableau de bord', icon: IconDashboard, end: true },
  { to: '/demandes', label: 'Demandes', icon: IconInbox },
  { to: '/utilisateurs', label: 'Utilisateurs', icon: IconUsers },
  { to: '/materiel', label: 'Matériel', icon: IconBox },
  { to: '/historique', label: 'Historique', icon: IconHistory },
];

const ROLES = { admin: 'Administrateur', rh: 'RH', employe: 'Employé' };
const TYPES = { conge: 'congé', permission: 'permission', materiel: 'matériel' };

export default function Layout() {
  const { user, logout } = useAuth();
  const { connecte } = useRealtime();
  const [enAttente, setEnAttente] = useState(null);
  const notify = useToast();

  // Le compteur du menu est chargé une fois puis entretenu par les diffusions :
  // il reste juste quelle que soit la page ouverte.
  useEffect(() => {
    api
      .demandes({ statut: 'en_attente' })
      .then((liste) => setEnAttente(liste.length))
      .catch(() => {});
  }, []);

  useRealtimeEvent('demande.deposee', ({ demande }) => {
    setEnAttente((n) => (n ?? 0) + 1);
    notify(`Nouvelle demande de ${TYPES[demande.type] ?? demande.type} : ${nomComplet(demande.utilisateur)}`);
  });

  useRealtimeEvent('demande.traitee', () => {
    setEnAttente((n) => Math.max(0, (n ?? 1) - 1));
  });

  return (
    <div className="coquille">
      <aside className="menu">
        <div className="marque">
          <Mark size={22} />
          Onélé
        </div>

        <nav aria-label="Navigation principale">
          <ul>
            {LINKS.map(({ to, label, icon: Icon, end }) => (
              <li key={to}>
                <NavLink to={to} end={end}>
                  <Icon />
                  {label}
                  {to === '/demandes' && enAttente > 0 && (
                    <span className="menu-compte" aria-label={`${enAttente} en attente`}>{enAttente}</span>
                  )}
                </NavLink>
              </li>
            ))}
          </ul>
        </nav>

        <div className="menu-pied">
          <span
            className={`liaison ${connecte ? 'on' : ''}`}
            title={
              connecte
                ? 'Connecté au serveur temps réel : les demandes arrivent sans rechargement.'
                : 'Temps réel indisponible : lancez « php artisan reverb:start ».'
            }
          >
            {connecte ? 'En direct' : 'Hors ligne'}
          </span>
          <div className="menu-compte-actif">
            <Avatar prenom={user?.prenom} nom={user?.nom} />
            <span className="qui">
              <strong>{nomComplet(user)}</strong>
              <span>{ROLES[user?.role] ?? user?.role}</span>
            </span>
            <button type="button" className="btn-icone" onClick={logout} title="Se déconnecter" aria-label="Se déconnecter">
              <IconLogout />
            </button>
          </div>
        </div>
      </aside>

      <main className="contenu">
        <Outlet />
      </main>
    </div>
  );
}
