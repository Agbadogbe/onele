/** Formatage à la française. L'API renvoie des dates ISO (2026-09-04). */

const MOIS = ['janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin', 'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.'];

/**
 * « 2026-09-04 » lu comme un jour local. `new Date(iso)` le lirait en temps
 * universel et reculerait d'un jour à l'ouest de Greenwich.
 */
export function lireJour(iso) {
  const [annee, mois, jour] = iso.slice(0, 10).split('-').map(Number);
  return new Date(annee, mois - 1, jour);
}

export function ajouterJours(date, nombre) {
  return new Date(date.getFullYear(), date.getMonth(), date.getDate() + nombre);
}

/** Écart en jours pleins ; l'arrondi absorbe les changements d'heure. */
export function ecartJours(de, a) {
  return Math.round((a - de) / 86400000);
}

export function aujourdhui() {
  const d = new Date();
  return new Date(d.getFullYear(), d.getMonth(), d.getDate());
}

/** Le lundi de la semaine qui contient la date. */
export function lundi(date) {
  return ajouterJours(date, -((date.getDay() + 6) % 7));
}

export function moisCourt(date) {
  return MOIS[date.getMonth()];
}

/** « 1er », « 2 », « 3 »… : seul le premier du mois est ordinal en français. */
function quantieme(date) {
  return date.getDate() === 1 ? '1er' : String(date.getDate());
}

export function jourMois(date) {
  return `${quantieme(date)} ${moisCourt(date)}`;
}

/** « 4 au 8 janv. 2027 » : le mois et l'année ne sont écrits qu'une fois s'ils sont communs. */
export function formatPeriode(debutIso, finIso) {
  if (!debutIso) return '';
  const debut = lireJour(debutIso);
  const fin = lireJour(finIso ?? debutIso);
  const terme = `${jourMois(fin)} ${fin.getFullYear()}`;

  if (ecartJours(debut, fin) === 0) return terme;
  if (debut.getFullYear() !== fin.getFullYear()) return `${jourMois(debut)} ${debut.getFullYear()} au ${terme}`;
  if (debut.getMonth() !== fin.getMonth()) return `${jourMois(debut)} au ${terme}`;
  return `${quantieme(debut)} au ${terme}`;
}

/** « aujourd'hui », « demain », « dans 5 jours », « commencé il y a 2 jours ». */
export function echeance(debutIso) {
  const n = ecartJours(aujourdhui(), lireJour(debutIso));
  if (n === 0) return "aujourd'hui";
  if (n === 1) return 'demain';
  if (n > 1) return `dans ${n} jours`;
  return n === -1 ? 'depuis hier' : `depuis ${-n} jours`;
}

/** « annuel » → « Annuel ». */
export function capitaliser(texte) {
  if (!texte) return texte;
  return texte.charAt(0).toUpperCase() + texte.slice(1);
}

/** « 1 compte », « 7 comptes ». Zéro reste au singulier, comme le veut l'usage. */
export function pluriel(nombre, singulier, forme = `${singulier}s`) {
  return `${nombre} ${nombre > 1 ? forme : singulier}`;
}

/** L'API renvoie « 14:00:00 » ; on écrit « 14 h » ou « 14 h 30 », en espaces insécables. */
function heure(valeur) {
  if (!valeur) return '';
  const [h, m] = valeur.split(':');
  return m === '00' ? `${Number(h)}\u00a0h` : `${Number(h)}\u00a0h\u00a0${m}`;
}

/** Ce que la demande demande, en une ligne. */
export function detailDemande(demande) {
  const d = demande.detail;
  if (!d) return '';
  if (demande.type === 'conge') return `${capitaliser(d.type_conge)}, ${pluriel(d.nombre_jours, 'jour')}`;
  if (demande.type === 'permission') return `${d.motif}, ${heure(d.heure_debut)} à ${heure(d.heure_fin)}`;
  if (demande.type === 'materiel') return d.quantite > 1 ? `${d.materiel?.nom}, ${d.quantite} unités` : d.materiel?.nom ?? '';
  return '';
}

export function nomComplet(personne) {
  return personne ? `${personne.prenom ?? ''} ${personne.nom ?? ''}`.trim() : '';
}
