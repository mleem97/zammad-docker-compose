#!/usr/bin/env bash
set -euo pipefail

# This script is for disposable CI runners, never for production.
compose=(docker compose -p zammad-ci -f docker-compose.yml)
ready() {
  local -a cmd=("$@")
  timeout 600 "${cmd[@]}" wait zammad-init
  for i in $(seq 1 90); do
    if "${cmd[@]}" exec -T zammad-nginx curl -fsS http://127.0.0.1:8080 | grep -q Zammad; then
      return 0
    fi
    sleep 5
  done
  return 1
}
sql() {
  "${compose[@]}" exec -T zammad-postgresql sh -ec '
    PGPASSWORD="$ZAMMAD_DB_PASS" psql -h 127.0.0.1 -U "$ZAMMAD_DB_USER" -d "$ZAMMAD_DB" -v ON_ERROR_STOP=1 -Atc "$1"
  ' sh "$1"
}
# Upgrade from the PR base when its five core images are digest-pinned.
# During onboarding the old floating tags are not a reproducible baseline.
if [[ -n "${BASE_SHA:-}" ]]; then
  git show "$BASE_SHA:docker-compose.yml" > /tmp/zammad-base-compose.yml
  if [[ "$(grep -cE 'image:.*@sha256:[a-f0-9]{64}' /tmp/zammad-base-compose.yml || true)" -eq 5 ]]; then
    base=(docker compose -p zammad-ci -f /tmp/zammad-base-compose.yml)
    "${base[@]}" pull
    "${base[@]}" up -d
    ready "${base[@]}"
  else
    echo "::notice::Base images are not all digest-pinned; testing candidate redeployment instead."
    "${compose[@]}" pull
    "${compose[@]}" up -d
    ready "${compose[@]}"
  fi
else
  "${compose[@]}" pull
  "${compose[@]}" up -d
  ready "${compose[@]}"
fi

sql "CREATE TABLE IF NOT EXISTS ci_upgrade_probe (id integer PRIMARY KEY); INSERT INTO ci_upgrade_probe VALUES (12345) ON CONFLICT DO NOTHING;"
"${compose[@]}" exec -T zammad-railsserver sh -ec 'echo persistent > /opt/zammad/storage/ci-upgrade-probe'

# Same project and volumes; never delete volumes between versions.
"${compose[@]}" pull
"${compose[@]}" up -d --force-recreate
ready "${compose[@]}"
test "$(sql 'SELECT id FROM ci_upgrade_probe WHERE id=12345')" = 12345
"${compose[@]}" exec -T zammad-railsserver grep -x persistent /opt/zammad/storage/ci-upgrade-probe
"${compose[@]}" exec -T zammad-redis redis-cli ping | grep -x PONG
"${compose[@]}" exec -T zammad-railsserver curl -fsS http://zammad-elasticsearch:9200/ >/dev/null
