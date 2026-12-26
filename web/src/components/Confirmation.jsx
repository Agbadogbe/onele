import { useState } from 'react';
import Modal from './Modal';

/** Demande un accord avant une action qu'on ne peut pas défaire d'un clic. */
export default function Confirmation({ titre, texte, action, onConfirmer, onClose }) {
  const [envoi, setEnvoi] = useState(false);

  async function confirmer() {
    setEnvoi(true);
    await onConfirmer();
    onClose();
  }

  return (
    <Modal
      title={titre}
      onClose={onClose}
      footer={
        <>
          <button type="button" className="btn" onClick={onClose}>Annuler</button>
          <button type="button" className="btn danger" onClick={confirmer} disabled={envoi}>{action}</button>
        </>
      }
    >
      <p className="secondaire">{texte}</p>
    </Modal>
  );
}
