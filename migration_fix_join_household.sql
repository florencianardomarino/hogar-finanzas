-- =====================================================================
-- CORRECCIÓN: unirse a un hogar con código de invitación
-- Ejecutar UNA VEZ en el editor SQL de Supabase (es idempotente).
--
-- Error que corrige: 'column reference "household_id" is ambiguous'.
-- La función devuelve una columna llamada household_id y el ON CONFLICT
-- usaba ese mismo nombre, así que Postgres no sabía a cuál se refería.
-- "#variable_conflict use_column" le indica que, ante la duda, es la
-- columna de la tabla.
-- =====================================================================
CREATE OR REPLACE FUNCTION public.join_household(invite TEXT)
RETURNS TABLE (household_id UUID, household_name TEXT, already_member BOOLEAN)
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
#variable_conflict use_column
DECLARE
    h public.households%ROWTYPE;
    inserted INTEGER;
BEGIN
    IF auth.uid() IS NULL THEN
        RAISE EXCEPTION 'not_authenticated';
    END IF;

    SELECT * INTO h FROM public.households
    WHERE invite_code = upper(btrim(invite));

    IF NOT FOUND THEN
        RAISE EXCEPTION 'invalid_invite_code';
    END IF;

    INSERT INTO public.household_members (household_id, user_id, role)
    VALUES (h.id, auth.uid(), 'collaborator')
    ON CONFLICT (household_id, user_id) DO NOTHING;
    GET DIAGNOSTICS inserted = ROW_COUNT;

    RETURN QUERY SELECT h.id, h.name, (inserted = 0);
END;
$$;

REVOKE ALL ON FUNCTION public.join_household(TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.join_household(TEXT) TO authenticated;

NOTIFY pgrst, 'reload schema';
