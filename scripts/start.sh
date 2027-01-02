#!/usr/bin/env bash
# Starts the stack with the named add-ons, those of .env, and those that run already.
# shellcheck disable=SC1091,SC2154
. "$(dirname "$0")/lib.sh"

available=$("${compose[@]}" config --profiles)
running=$("${compose[@]}" --profile '*' ps --format '{{.Label "elastdocker.addon"}}')
addons=$(printf '%s\n' "$@" "${COMPOSE_PROFILES:-}" "$running" | tr , '\n' | sed '/^$/d' | sort -u)

unknown=$(comm -23 <(echo "$addons" | sed '/^$/d') <(echo "$available" | sort))
if [ -n "$unknown" ]; then
  echo "There is no add-on named:" "$unknown" >&2
  echo "Name one or more of:" "$available" >&2
  exit 1
fi

if grep -qx tailscale <<<"$addons" && [ -z "${TS_AUTHKEY:-}" ]; then
  echo "The tailscale add-on needs an auth key. Create one at https://login.tailscale.com/admin/settings/keys" >&2
  echo "and set TS_AUTHKEY in .env." >&2
  exit 1
fi

COMPOSE_PROFILES=$(echo "$addons" | paste -sd, -)
export COMPOSE_PROFILES
# A build attestation holds the time, so it would give an unchanged image a new ID and restart its containers.
export BUILDX_NO_DEFAULT_ATTESTATIONS=1
"${compose[@]}" up --detach --build --remove-orphans --wait

echo
login="changeme as the password"
if [ -n "${ELASTIC_PASSWORD:-}" ]; then login="the password of .env"; fi
echo "Kibana:    https://localhost:$(port kibana 5601)   log in as elastic, with $login"
echo "Your apps: http://localhost:$(port collector 4318)    settings: mise run elk:connect"
if [[ ",$COMPOSE_PROFILES," == *,demo,* ]]; then echo "Demo shop: http://localhost:$(port demo-shop 8080)"; fi
days=$(trial_days_left)
if [ -n "$days" ]; then echo "The trial license ends in $days days. Then the stack switches to the free Basic license."; fi
