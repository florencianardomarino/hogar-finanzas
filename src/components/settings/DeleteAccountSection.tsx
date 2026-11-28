import React, { useState } from 'react';
import { UserX } from 'lucide-react';
import { useApp } from '../../context/AppContext';
import { Panel } from '../ui/Panel';
import { Spinner } from '../ui/Spinner';

const CONFIRM_WORD = 'ELIMINAR';

/** Eliminar la propia cuenta de usuario. Disponible para cualquier miembro, no solo administradores. */
export const DeleteAccountSection: React.FC = () => {
  const { user, deleteAccount } = useApp();
  const [open, setOpen] = useState(false);
  const [confirmText, setConfirmText] = useState('');
  const [working, setWorking] = useState(false);

  const canConfirm = confirmText.trim().toUpperCase() === CONFIRM_WORD && !working;

  const close = () => {
    if (working) return;
    setOpen(false);
    setConfirmText('');
  };

  const handleConfirm = async () => {
    if (!canConfirm) return;
    setWorking(true);
    try {
      await deleteAccount();
      // La sesión se cierra y la app vuelve a la pantalla de ingreso
    } catch {
      // El contexto ya muestra el aviso de error
      setWorking(false);
    }
  };

  return (
    <>
      <div className="glass-panel p-5 rounded-3xl border border-brand-rose/30 flex flex-col gap-3 mx-4 mt-2 mb-4">
        <div className="flex items-center gap-2 text-brand-rose">
          <UserX size={16} />
          <h3 className="text-sm font-bold">Eliminar mi cuenta</h3>
        </div>
        <p className="text-xs text-lux-muted leading-relaxed">
          Borra tu usuario de Homeflow. Los hogares que compartís siguen funcionando para los demás miembros.
        </p>
        <button
          type="button"
          onClick={() => setOpen(true)}
          className="self-start px-4 py-2.5 rounded-2xl text-xs font-bold border border-brand-rose/40 text-brand-rose hover:bg-brand-rose/10 transition-colors cursor-pointer"
        >
          Eliminar mi cuenta…
        </button>
      </div>

      <Panel isOpen={open} onClose={close} title="Eliminar mi cuenta">
        <div className="flex flex-col gap-5">
          <div className="flex flex-col gap-2 text-xs text-lux-muted leading-relaxed">
            <p>
              Vas a eliminar la cuenta <strong className="text-lux-text">{user?.email}</strong>. No se puede deshacer.
            </p>
            <ul className="list-disc pl-4 flex flex-col gap-1">
              <li>
                <strong className="text-lux-text">Hogares donde sos el único miembro:</strong> se eliminan con todos sus
                datos. Si querés conservarlos, descargá antes una copia desde "Restablecer datos".
              </li>
              <li>
                <strong className="text-lux-text">Hogares compartidos:</strong> salís del hogar y los datos quedan para
                el resto. Si eras el único administrador, pasa a serlo el miembro más antiguo.
              </li>
            </ul>
          </div>

          <div className="flex flex-col gap-1.5">
            <label htmlFor="delete-account-confirm" className="text-xs font-semibold text-lux-muted uppercase tracking-wider">
              Para confirmar, escribí <span className="text-lux-text">{CONFIRM_WORD}</span>
            </label>
            <input
              id="delete-account-confirm"
              type="text"
              value={confirmText}
              onChange={(e) => setConfirmText(e.target.value)}
              disabled={working}
              autoComplete="off"
              className="w-full bg-lux-bg/60 border border-lux-border/60 focus:border-brand-rose rounded-2xl px-4 py-3 text-sm text-lux-text"
            />
          </div>

          <button
            type="button"
            onClick={handleConfirm}
            disabled={!canConfirm}
            aria-busy={working}
            className="w-full bg-gradient-to-r from-brand-rose to-red-600 text-white text-sm font-bold py-3.5 rounded-2xl shadow-lg transition-all active:scale-[0.98] cursor-pointer flex items-center justify-center gap-2 disabled:opacity-50 disabled:cursor-not-allowed"
          >
            {working && <Spinner />}
            {working ? 'Eliminando cuenta…' : 'Eliminar mi cuenta definitivamente'}
          </button>
        </div>
      </Panel>
    </>
  );
};
