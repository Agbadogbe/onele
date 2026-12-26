import { useState } from 'react';
import { jourMois, lireJour, pluriel } from '../format';

/** Plafond de l'axe : toujours pair, pour que la graduation du milieu soit un entier. */
function plafond(valeur) {
  if (valeur <= 4) return 4;
  const pas = valeur <= 12 ? 2 : valeur <= 40 ? 10 : 20;
  return Math.ceil(valeur / pas) * pas;
}

const SERIES = [
  { cle: 'deposees', label: 'Déposées', classe: 'dep' },
  { cle: 'traitees', label: 'Traitées', classe: 'tr' },
];

/**
 * Demandes par semaine, en colonnes groupées. Les dépôts portent l'accent, les
 * décisions restent en gris : c'est l'écart entre les deux qui se lit. Seule la
 * semaine la plus chargée est étiquetée, le reste se lit au survol ou au clavier.
 */
export default function Bars({ semaines }) {
  const [actif, setActif] = useState(null);

  const haut = plafond(Math.max(1, ...semaines.flatMap((s) => [s.deposees, s.traitees])));
  const graduations = [haut, haut / 2, 0];
  const sommet = semaines.reduce((best, s, i) => (s.deposees > semaines[best].deposees ? i : best), 0);

  return (
    <div className="graphe">
      <ul className="legende">
        {SERIES.map((s) => (
          <li key={s.cle}><i className={`cle ${s.classe}`} />{s.label}</li>
        ))}
      </ul>

      <div className="graphe-plan" aria-hidden="true">
        {graduations.map((g) => (
          <span className="graduation" key={g} style={{ bottom: `${(g / haut) * 100}%` }}><b>{g}</b></span>
        ))}

        {semaines.map((s, i) => (
          <div
            className="semaine"
            key={s.semaine}
            onMouseEnter={() => setActif(i)}
            onMouseLeave={() => setActif(null)}
          >
            {SERIES.map((serie) => (
              <i
                className={`colonne ${serie.classe}`}
                key={serie.cle}
                style={{ height: `${(s[serie.cle] / haut) * 100}%` }}
              />
            ))}
            {i === sommet && s.deposees > 0 && actif !== i && (
              <span className="sommet" style={{ bottom: `${(s.deposees / haut) * 100}%` }}>{s.deposees}</span>
            )}
            {actif === i && (
              <div className="bulle">
                <strong>Semaine du {jourMois(lireJour(s.semaine))}</strong>
                <span>{pluriel(s.deposees, 'déposée')}</span>
                <span>{pluriel(s.traitees, 'traitée')}</span>
              </div>
            )}
          </div>
        ))}
      </div>

      <div className="graphe-axe" aria-hidden="true">
        {semaines.map((s, i) => (
          <span key={s.semaine}>{i % 2 === 1 ? jourMois(lireJour(s.semaine)) : ''}</span>
        ))}
      </div>

      {/* La même chose en tableau, pour les lecteurs d'écran. */}
      <table className="sr-only">
        <caption>Demandes déposées et traitées par semaine</caption>
        <thead><tr><th>Semaine du</th><th>Déposées</th><th>Traitées</th></tr></thead>
        <tbody>
          {semaines.map((s) => (
            <tr key={s.semaine}>
              <td>{jourMois(lireJour(s.semaine))}</td><td>{s.deposees}</td><td>{s.traitees}</td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
