#!/usr/bin/env bash
# Runs against a fresh, isolated Postgres container with no host ports or data.
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
image="${AREAS_TEST_POSTGRES_IMAGE:-postgres:17-alpine}"
container="$(docker run --pull=never --rm -d --network none \
  -e POSTGRES_HOST_AUTH_METHOD=trust -e POSTGRES_DB=areas_test "$image")"
trap 'docker rm -f "$container" >/dev/null 2>&1 || true' EXIT
for ((i=0; i<60; i++)); do
  if docker exec "$container" pg_isready -h 127.0.0.1 -U postgres -d areas_test >/dev/null 2>&1; then
    break
  fi
  sleep 1
done
docker exec "$container" pg_isready -h 127.0.0.1 -U postgres -d areas_test
cat "$root/tests/areas-rls/areas_setup.sql" \
    "$root/supabase/migrations/20261230093253_restrict_areas_to_public_reads.sql" \
    "$root/tests/areas-rls/areas_assertions.sql" |
  docker exec -i "$container" psql -X -U postgres -d areas_test -v ON_ERROR_STOP=1
