# shellcheck shell=bash
# Sourced by the other scripts. $1 is the compose command of the stack to work with.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
read -ra compose <<<"$1"
shift

port() { # <service> <container port>: the port on this machine
  local address
  address=$("${compose[@]}" --profile '*' port "$1" "$2" 2>/dev/null) ||
    { echo "The stack does not run. Start it with: mise run elk" >&2 && return 1; }
  echo "${address##*:}"
}

elasticsearch() { # <path> [curl options]
  local path=$1
  shift
  curl -sS --max-time 30 --cacert secrets/certs/ca/ca.crt -u "elastic:${ELASTIC_PASSWORD:-changeme}" \
    -H 'Content-Type: application/json' "https://localhost:$(port elasticsearch 9200)$path" "$@"
}

trial_days_left() { # empty for a license without an end
  local expires
  expires=$(elasticsearch '/_license?filter_path=license.expiry_date_in_millis' | tr -dc 0-9)
  if [ -n "$expires" ]; then echo $(((expires / 1000 - $(date +%s)) / 86400)); fi
}
