import { useState } from 'react';
import { Navigate } from 'react-router-dom';
import { useAuth } from '../context/AuthContext';
import { ajouterJours, aujourdhui, capitaliser, ecartJours, lundi } from '../format';
import Erreur from '../components/Erreur';
import Mark from '../components/Mark';

const JOURS = ['Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi', 'Dimanche'];

/** La page du mois en cours, comme un calendrier mural. */
function CalendrierMural() {
  const jourJ = aujourdhui();
  const premier = new Date(jourJ.getFullYear(), jourJ.getMonth(), 1);
  const dernier = new Date(jourJ.getFullYear(), jourJ.getMonth() + 1, 0);
  const depart = lundi(premier);
  const cases = Math.ceil((ecartJours(depart, dernier) + 1) / 7) * 7;

  return (
    <aside className="mural" aria-hidden="true">
      <p className="mural-mois">
        {capitaliser(premier.toLocaleDateString('fr-FR', { month: 'long' }))} <span>{premier.getFullYear()}</span>
      </p>
      <div className="mural-jours">{JOURS.map((j) => <span key={j}>{j}</span>)}</div>
      <div className="mural-grille">
        {Array.from({ length: cases }, (_, i) => {
          const date = ajouterJours(depart, i);
          const classes = [
            i % 7 > 4 && 'repos',
            date.getMonth() !== premier.getMonth() && 'hors',
            ecartJours(jourJ, date) === 0 && 'jour-j',
          ].filter(Boolean).join(' ');
          return <span key={i} className={classes}><b>{date.getDate()}</b></span>;
        })}
      </div>
    </aside>
  );
}

export default function Login() {
  const { user, login } = useAuth();
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [error, setError] = useState(null);
  const [submitting, setSubmitting] = useState(false);

  if (user) return <Navigate to="/" replace />;

  async function handleSubmit(e) {
    e.preventDefault();
    setError(null);
    setSubmitting(true);
    try {
      await login(email, password);
    } catch (err) {
      setError(err.message ?? 'Connexion impossible.');
    } finally {
      setSubmitting(false);
    }
  }

  return (
    <div className="connexion">
      <main>
        <div className="marque">
          <Mark size={22} />
          Onélé
        </div>

        <form onSubmit={handleSubmit}>
          <h1>Connexion à l’administration</h1>
          <p className="secondaire">
            Pour traiter les demandes de congés, de permissions et de matériel.
          </p>

          {error && <Erreur>{error}</Erreur>}

          <label className="champ">
            <span>Email</span>
            <input
              type="email"
              required
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              autoComplete="username"
            />
          </label>

          <label className="champ">
            <span>Mot de passe</span>
            <input
              type="password"
              required
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              autoComplete="current-password"
            />
          </label>

          <button className="btn primaire lg" type="submit" disabled={submitting}>
            {submitting ? 'Connexion…' : 'Se connecter'}
          </button>

          <p className="connexion-demo">
            Compte de démonstration : admin@onele.test, mot de passe « password »
          </p>
        </form>

        <p className="connexion-pied">
          Réservé aux RH et aux administrateurs. Les employés se connectent depuis l’application mobile.
        </p>
      </main>
      <CalendrierMural />
    </div>
  );
}
