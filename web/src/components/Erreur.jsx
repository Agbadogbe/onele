import { IconAlert } from './Icons';

/** Message d'erreur, avec un nouvel essai quand il a un sens. */
export default function Erreur({ children, onReessayer }) {
  return (
    <div className="erreur" role="alert">
      <IconAlert />
      <span>{children}</span>
      {onReessayer && <button type="button" className="btn sm" onClick={onReessayer}>Réessayer</button>}
    </div>
  );
}
