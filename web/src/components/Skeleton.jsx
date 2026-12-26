/**
 * Lignes d'attente : la page garde sa structure au lieu de sauter quand les
 * données arrivent.
 */
export default function TableSkeleton({ rows = 6 }) {
  return (
    <div role="status" aria-label="Chargement">
      {Array.from({ length: rows }, (_, i) => (
        <div className="attente-ligne" key={i}>
          <i style={{ width: '18%' }} />
          <i style={{ width: '12%' }} />
          <i style={{ width: `${32 - (i % 3) * 6}%` }} />
        </div>
      ))}
    </div>
  );
}
