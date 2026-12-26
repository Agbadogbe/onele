const LABELS = {
  en_attente: ['En attente', 'attente'],
  validee: ['Validée', 'ok'],
  refusee: ['Refusée', 'non'],
};

/** Un point et un mot : le mot porte l'information, la couleur la double. */
export default function StatusBadge({ statut }) {
  const [label, ton] = LABELS[statut] ?? [statut, ''];
  return <span className={`statut ${ton}`}>{label}</span>;
}
