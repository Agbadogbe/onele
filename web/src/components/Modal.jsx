import { useId, useLayoutEffect, useRef } from 'react';
import { createPortal } from 'react-dom';
import { IconX } from './Icons';

/**
 * Fenêtre modale sur l'élément natif `dialog` : le navigateur retient le focus
 * à l'intérieur, gère Échap et rend le focus au bouton d'origine à la fermeture.
 */
export default function Modal({ title, onClose, children, footer }) {
  const dialogue = useRef(null);
  const idTitre = useId();

  // `useLayoutEffect` : son nettoyage passe avant le retrait du dialogue de la
  // page. Fermé après coup, il ne pourrait plus rendre le focus.
  useLayoutEffect(() => {
    const element = dialogue.current;
    if (!element.open) element.showModal();
    const defilement = document.body.style.overflow;
    document.body.style.overflow = 'hidden';
    return () => {
      document.body.style.overflow = defilement;
      element.close();
    };
  }, []);

  return createPortal(
    <dialog
      ref={dialogue}
      className="modal"
      aria-labelledby={idTitre}
      onCancel={(e) => {
        e.preventDefault();
        onClose();
      }}
      onMouseDown={(e) => {
        // Le fond appartient au dialogue : seul un clic hors du cadre l'atteint.
        if (e.target === e.currentTarget) onClose();
      }}
    >
      <div className="modal-cadre">
        <div className="modal-head">
          <h2 id={idTitre}>{title}</h2>
          <button type="button" className="btn-icone" onClick={onClose} aria-label="Fermer">
            <IconX />
          </button>
        </div>
        <div className="modal-body">{children}</div>
        {footer && <div className="modal-actions">{footer}</div>}
      </div>
    </dialog>,
    document.body,
  );
}
