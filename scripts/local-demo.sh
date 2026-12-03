#!/usr/bin/env bash
# Run the Helix dashboard locally for a demo, with sample incidents and
# sign-in off. Uses its own database (helix_demo_local), so it never touches
# the main local database or the hosted one.
#
#   scripts/local-demo.sh           start (seeds the first time only)
#   scripts/local-demo.sh --reset   wipe the demo database and seed it fresh
#
# Ctrl+C stops the server. The Postgres container keeps running; stop it
# with `docker stop helix-postgres`.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
cd "${REPO_ROOT}"

CONTAINER=helix-postgres
DB=helix_demo_local
PORT="${PORT:-8800}"
URL="http://127.0.0.1:${PORT}"

export HELIX_DATABASE_URL="postgresql+psycopg://helix:helix@127.0.0.1:5432/${DB}"
export HELIX_API_BIND=127.0.0.1
export HELIX_API_PORT="${PORT}"
export HELIX_SERVICE_REGISTRY=        # people and services come from the database
export HELIX_GITHUB_OAUTH_CLIENT_ID=  # sign-in off: opens straight to the dashboard

if ss -ltn 2>/dev/null | grep -q ":${PORT} "; then
  echo "Port ${PORT} is already in use. Stop whatever is on it, or run PORT=8801 $0" >&2
  exit 1
fi

echo "Starting Postgres (${CONTAINER})..."
docker start "${CONTAINER}" >/dev/null
for _ in $(seq 1 30); do
  docker exec "${CONTAINER}" pg_isready -U helix -q && break
  sleep 1
done

db_exists() {
  docker exec "${CONTAINER}" psql -U helix -d helix -tAc \
    "select 1 from pg_database where datname='${DB}'" | grep -q 1
}

if [[ "${1:-}" == "--reset" ]] && db_exists; then
  echo "Resetting ${DB}..."
  docker exec "${CONTAINER}" dropdb -U helix "${DB}"
fi

if ! db_exists; then
  echo "Creating ${DB} and seeding sample incidents (about a minute)..."
  docker exec "${CONTAINER}" createdb -U helix "${DB}"
  uv run alembic -c state/migrations/alembic.ini upgrade head
  uv run helix team import
  uv run helix seed-demo
else
  uv run alembic -c state/migrations/alembic.ini upgrade head >/dev/null 2>&1
fi

# Open the browser once the server answers.
(
  for _ in $(seq 1 30); do
    if curl -s -o /dev/null "${URL}/ui/incidents"; then
      xdg-open "${URL}" >/dev/null 2>&1 || true
      break
    fi
    sleep 1
  done
) &

echo
echo "Helix is starting at ${URL} (Ctrl+C to stop)"
echo
exec uv run helix serve
