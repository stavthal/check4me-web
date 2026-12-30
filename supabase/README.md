# Areas lookup access migration

This repository previously had no checked-in baseline database migrations.
This migration is incremental for the existing Check4Me schema, **not** a
complete fresh database bootstrap.

## Expected access

- Signed-out visitors: read the public area lookup (`id`, `name`) for registration.
- Signed-in clients/checkers: read the lookup for requests, login and hydration.
- Neither browser role can insert, update, delete, truncate or otherwise manage the table.
- Existing trusted database-owner/service-role administration retains access.
  No browser role or user-editable metadata is used to authorize writes.

No application code changes are required: the checked-in area callers are all
read-only. Public reads are intentional; do not put private fields in this lookup.

## Test locally

With Docker running and a locally available `postgres:17-alpine` image:

```bash
bash tests/areas-rls/test_areas_rls.sh
```

The test creates synthetic rows and the three roles in a disposable, unlinked
Postgres instance; checks permissions and the application SELECT shapes; verifies
actual INSERT, UPDATE, DELETE and TRUNCATE failures for both browser roles; verifies
trusted writes still work and the original rows are unchanged. No production
credentials or data are required. This is database-level coverage, not a
full Nuxt/PostgREST browser test.

## Rollout (separate approval required)

Confirm the target schema/grants and migration history against the intended
environment first. Do not blindly run `supabase db push` with this partial
migration history. Apply only the reviewed migration via the project's approved
migration procedure in staging, then verify registration in a signed-out
browser, area selection in client requests, login/hydration, and trusted area
maintenance. After an approved production rollout, recheck Security Advisor and
the effective grants. Do not run destructive authorization probes in production.
If another policy or area-management path exists in the deployed schema, stop
and review the migration before applying it.

References: [RLS](https://supabase.com/docs/guides/database/postgres/row-level-security),
[Data API grants](https://supabase.com/docs/guides/api/securing-your-api).
