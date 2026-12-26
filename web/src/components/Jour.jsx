import { lireJour, moisCourt } from '../format';

/** Feuillet d'éphéméride : le jour en grand, le mois dessous. */
export default function Jour({ iso }) {
  const date = lireJour(iso);
  return (
    <time className="jour" dateTime={iso}>
      <b>{date.getDate()}</b>
      <span>{moisCourt(date)}</span>
    </time>
  );
}
