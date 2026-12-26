import { TypeIcon } from './Icons';

const LABELS = { conge: 'Congé', permission: 'Permission', materiel: 'Matériel' };

export default function TypeChip({ type }) {
  return (
    <span className="type">
      <TypeIcon type={type} />
      {LABELS[type] ?? type}
    </span>
  );
}
