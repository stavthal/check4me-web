DO $$
DECLARE
  target_role text;
  privilege text;
BEGIN
  IF NOT (SELECT relrowsecurity FROM pg_class WHERE oid = 'public.areas'::regclass) THEN
    RAISE EXCEPTION 'RLS is not enabled';
  END IF;

  FOREACH target_role IN ARRAY ARRAY['anon', 'authenticated'] LOOP
    IF NOT has_table_privilege(target_role, 'public.areas', 'SELECT') THEN
      RAISE EXCEPTION '% lost read access', target_role;
    END IF;
    FOREACH privilege IN ARRAY ARRAY['INSERT', 'UPDATE', 'DELETE', 'TRUNCATE', 'REFERENCES', 'TRIGGER'] LOOP
      IF has_table_privilege(target_role, 'public.areas', privilege) THEN
        RAISE EXCEPTION '% retained %', target_role, privilege;
      END IF;
    END LOOP;
  END LOOP;
END $$;

-- Run the real SQL shapes used by registration/request picker and login.
-- Both roles must see exactly the existing seeded rows.
SET ROLE anon;
DO $$
DECLARE
  operation text;
BEGIN
  IF (SELECT count(*) FROM (SELECT id, name FROM public.areas) AS picker) <> 2
     OR (SELECT name FROM public.areas WHERE id = 1) IS DISTINCT FROM 'Synthetic area A'
  THEN RAISE EXCEPTION 'Anonymous area picker regression'; END IF;

  FOREACH operation IN ARRAY ARRAY[
    'INSERT INTO public.areas VALUES (3, ''unauthorized'')',
    'UPDATE public.areas SET name = ''unauthorized'' WHERE id = 1',
    'DELETE FROM public.areas WHERE id = 1',
    'TRUNCATE public.areas'
  ] LOOP
    BEGIN
      EXECUTE operation;
      RAISE EXCEPTION 'Anonymous write unexpectedly succeeded: %', operation;
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
  END LOOP;
END $$;
RESET ROLE;

SET ROLE authenticated;
DO $$
DECLARE
  operation text;
BEGIN
  IF (SELECT count(*) FROM (SELECT * FROM public.areas) AS picker) <> 2
     OR (SELECT name FROM public.areas WHERE id = 2) IS DISTINCT FROM 'Synthetic area B'
  THEN RAISE EXCEPTION 'Authenticated area picker/login regression'; END IF;

  FOREACH operation IN ARRAY ARRAY[
    'INSERT INTO public.areas VALUES (3, ''unauthorized'')',
    'UPDATE public.areas SET name = ''unauthorized'' WHERE id = 1',
    'DELETE FROM public.areas WHERE id = 1',
    'TRUNCATE public.areas'
  ] LOOP
    BEGIN
      EXECUTE operation;
      RAISE EXCEPTION 'Authenticated write unexpectedly succeeded: %', operation;
    EXCEPTION WHEN insufficient_privilege THEN NULL;
    END;
  END LOOP;
END $$;
RESET ROLE;

-- Existing privileged maintenance path still works.
SET ROLE service_role;
INSERT INTO public.areas VALUES (3, 'Synthetic area C');
UPDATE public.areas SET name = 'Synthetic area updated' WHERE id = 3;
DO $$ BEGIN
  IF (SELECT name FROM public.areas WHERE id = 3) IS DISTINCT FROM 'Synthetic area updated' THEN
    RAISE EXCEPTION 'Trusted write failed';
  END IF;
END $$;
DELETE FROM public.areas WHERE id = 3;
RESET ROLE;
DO $$ BEGIN
  IF (SELECT array_agg(name ORDER BY id) FROM public.areas)
     IS DISTINCT FROM ARRAY['Synthetic area A', 'Synthetic area B']::text[]
  THEN RAISE EXCEPTION 'Original rows changed'; END IF;
END $$;

SELECT 'PASS: RLS enabled, public reads preserved, 8 unauthorized writes denied, trusted maintenance preserved' AS result;
