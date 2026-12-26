import { useState } from 'react';
import {
  ajouterJours, aujourdhui, ecartJours, formatPeriode, jourMois, lireJour, lundi, nomComplet,
} from '../format';
import { IconClock, IconDroite, IconGauche } from './Icons';

const JOURS = 28;
const INITIALES = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

/**
 * Place chaque absence sur la première piste libre : deux absences qui se
 * chevauchent chez une même personne s'empilent au lieu de se recouvrir.
 */
function repartir(absences) {
  const pistes = [];
  return absences
    .toSorted((a, b) => a.de - b.de)
    .map((absence) => {
      let piste = pistes.findIndex((fin) => fin < absence.de);
      if (piste === -1) piste = pistes.length;
      pistes[piste] = absence.a;
      return { ...absence, piste };
    });
}

/** Les absences visibles dans la fenêtre, regroupées par personne. */
function parPersonne(demandes, debut) {
  const groupes = new Map();
  for (const d of demandes) {
    if (d.type === 'materiel' || d.statut === 'refusee' || !d.utilisateur) continue;
    const de = ecartJours(debut, lireJour(d.date_debut));
    const a = ecartJours(debut, lireJour(d.date_fin));
    if (a < 0 || de >= JOURS) continue;
    const groupe = groupes.get(d.utilisateur.id) ?? { personne: d.utilisateur, absences: [] };
    groupe.absences.push({ demande: d, de: Math.max(0, de), a: Math.min(JOURS - 1, a) });
    groupes.set(d.utilisateur.id, groupe);
  }
  return [...groupes.values()]
    .map((g) => ({ ...g, absences: repartir(g.absences) }))
    .sort((x, y) => x.personne.nom.localeCompare(y.personne.nom, 'fr'));
}

function decrire({ demande: d }) {
  const quoi = d.type === 'conge' ? `congé ${d.detail?.type_conge ?? ''}`.trim() : 'permission';
  const etat = d.statut === 'validee' ? 'validé' : 'en attente';
  const accord = d.type === 'permission' && d.statut === 'validee' ? 'e' : '';
  return `${nomComplet(d.utilisateur)}, ${quoi}, ${formatPeriode(d.date_debut, d.date_fin)}, ${etat}${accord}`;
}

/** Le planning mural : qui est absent, quand, et ce qui attend encore une décision. */
export default function Planning({ demandes }) {
  const [decalage, setDecalage] = useState(0);
  const [lue, setLue] = useState(null);

  const debut = ajouterJours(lundi(aujourdhui()), decalage * JOURS);
  const dates = Array.from({ length: JOURS }, (_, i) => ajouterJours(debut, i));
  const rang = ecartJours(debut, aujourdhui());
  const lignes = parPersonne(demandes, debut);

  function deplacer(pas) {
    setLue(null);
    setDecalage(pas === 0 ? 0 : decalage + pas);
  }

  return (
    <section className="bloc">
      <div className="bloc-tete">
        <h2>Planning des absences</h2>
        <span className="secondaire">{jourMois(debut)} au {jourMois(dates[JOURS - 1])}</span>
        <div className="planning-nav">
          <button type="button" className="btn-icone" onClick={() => deplacer(-1)} aria-label="Quatre semaines précédentes"><IconGauche /></button>
          <button type="button" className="btn sm" onClick={() => deplacer(0)} disabled={decalage === 0}>Aujourd’hui</button>
          <button type="button" className="btn-icone" onClick={() => deplacer(1)} aria-label="Quatre semaines suivantes"><IconDroite /></button>
        </div>
      </div>

      <div className="planning-defile" tabIndex={0} role="group" aria-label="Planning, défile horizontalement">
        <div className="planning">
          <div className="planning-ligne planning-dates" aria-hidden="true">
            <span />
            {dates.map((d, i) => (
              <span key={i} className={`${i % 7 > 4 ? 'repos' : ''} ${i === rang ? 'jour-j' : ''}`}>
                <small>{INITIALES[i % 7]}</small>
                <b>{d.getDate()}</b>
              </span>
            ))}
          </div>

          {lignes.length === 0 && (
            <p className="planning-vide">Aucune absence sur ces quatre semaines</p>
          )}

          {lignes.map(({ personne, absences }) => (
            <div className="planning-ligne" key={personne.id}>
              <span className="planning-nom" style={{ gridRow: `1 / span ${Math.max(...absences.map((x) => x.piste)) + 1}` }}>
                {nomComplet(personne)}
              </span>
              {absences.map((absence) => {
                const { demande: d, de, a, piste } = absence;
                const texte = decrire(absence);
                return (
                  <button
                    type="button"
                    key={d.id}
                    className={`absence ${d.statut === 'validee' ? 'validee' : 'attente'}`}
                    style={{ gridColumn: `${de + 2} / ${a + 3}`, gridRow: piste + 1 }}
                    aria-label={texte}
                    onMouseEnter={() => setLue(texte)}
                    onMouseLeave={() => setLue(null)}
                    onFocus={() => setLue(texte)}
                    onBlur={() => setLue(null)}
                    onClick={() => setLue(texte)}
                  >
                    {d.type === 'permission' ? <IconClock size={14} /> : a - de >= 2 && <span>{d.detail?.type_conge}</span>}
                  </button>
                );
              })}
            </div>
          ))}
        </div>
      </div>

      {/* La légende cède sa place au détail de l'absence survolée. */}
      <div className="planning-pied" aria-live="polite">
        {lue ? <span className="planning-lue">{lue}</span> : (
          <ul className="legende">
            <li><i className="cle absence validee" />Validée</li>
            <li><i className="cle absence attente" />En attente</li>
            <li><IconClock size={14} />Permission de quelques heures</li>
          </ul>
        )}
      </div>
    </section>
  );
}
