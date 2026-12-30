-- Synthetic fixture only: never execute against a hosted/linked database.
CREATE ROLE anon NOLOGIN;
CREATE ROLE authenticated NOLOGIN;
CREATE ROLE service_role NOLOGIN BYPASSRLS;
CREATE TABLE public.areas (id bigint PRIMARY KEY, name text NOT NULL);
GRANT ALL ON public.areas TO anon, authenticated, service_role;
INSERT INTO public.areas VALUES (1, 'Synthetic area A'), (2, 'Synthetic area B');
DO $$
BEGIN
  IF NOT has_table_privilege('anon', 'public.areas', 'INSERT') THEN
    RAISE EXCEPTION 'Fixture must reproduce original broad grants';
  END IF;
END $$;
