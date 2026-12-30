-- The registration page reads this lookup before authentication.
-- No area-management writes originate from the checked-in browser app.
BEGIN;

ALTER TABLE public.areas ENABLE ROW LEVEL SECURITY;

-- RLS alone does not cover every table privilege (e.g. TRUNCATE).
REVOKE ALL PRIVILEGES ON TABLE public.areas FROM PUBLIC, anon, authenticated;
GRANT SELECT ON TABLE public.areas TO anon, authenticated;

CREATE POLICY areas_read_lookup
  ON public.areas
  FOR SELECT
  TO anon, authenticated
  USING (true);

-- The existing trusted service_role and table-owner grants are unchanged.
COMMIT;
