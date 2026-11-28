-- =====================================================================
-- MIGRACIÓN: ELIMINAR LA PROPIA CUENTA DE USUARIO
-- Ejecutar UNA VEZ en el editor SQL de Supabase (es idempotente).
--
-- delete_my_account() borra al usuario que la llama (y solo a él):
--  * Hogares donde es el único miembro: se eliminan con todos sus datos.
--  * Hogares compartidos: sale del hogar y los datos quedan para el resto.
--    Si era el único administrador, pasa a serlo el miembro más antiguo.
--  * Finalmente se borra el usuario de auth.users (su perfil y membresías
--    se eliminan en cascada; lo que cargó queda con created_by = NULL).
-- =====================================================================
CREATE OR REPLACE FUNCTION public.delete_my_account()
RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
    uid UUID := auth.uid();
    m RECORD;
BEGIN
    IF uid IS NULL THEN
        RAISE EXCEPTION 'not_authenticated';
    END IF;

    FOR m IN SELECT household_id, role FROM public.household_members WHERE user_id = uid LOOP
        IF NOT EXISTS (
            SELECT 1 FROM public.household_members
            WHERE household_id = m.household_id AND user_id <> uid
        ) THEN
            -- Único miembro: se borra el hogar. Los gastos van primero porque su
            -- categoría está protegida con ON DELETE RESTRICT.
            DELETE FROM public.expenses
            WHERE month_id IN (SELECT id FROM public.months WHERE household_id = m.household_id);
            DELETE FROM public.households WHERE id = m.household_id;
        ELSIF m.role = 'admin' AND NOT EXISTS (
            SELECT 1 FROM public.household_members
            WHERE household_id = m.household_id AND user_id <> uid AND role = 'admin'
        ) THEN
            -- Era el único administrador: se promueve al miembro más antiguo
            UPDATE public.household_members
            SET role = 'admin'
            WHERE household_id = m.household_id
              AND user_id = (
                  SELECT user_id FROM public.household_members
                  WHERE household_id = m.household_id AND user_id <> uid
                  ORDER BY joined_at ASC
                  LIMIT 1
              );
        END IF;
    END LOOP;

    DELETE FROM auth.users WHERE id = uid;
END;
$$;

REVOKE ALL ON FUNCTION public.delete_my_account() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.delete_my_account() TO authenticated;

NOTIFY pgrst, 'reload schema';
