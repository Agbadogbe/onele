/** Initiales sur fond neutre. La couleur est réservée à ce qui a un sens. */
export default function Avatar({ prenom = '', nom = '' }) {
  return (
    <span className="avatar" aria-hidden="true">
      {`${prenom.charAt(0)}${nom.charAt(0)}` || '?'}
    </span>
  );
}
