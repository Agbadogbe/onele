export default function EmptyState({ titre, texte, action }) {
  return (
    <div className="vide">
      <strong>{titre}</strong>
      {texte && <p>{texte}</p>}
      {action}
    </div>
  );
}
