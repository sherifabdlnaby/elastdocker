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

as_lines() { # <name or list,of,names>...: sorted, each one once
  printf '%s\n' "$@" | tr , '\n' | sed '/^$/d' | sort -u
}

running_addons() { as_lines "$("${compose[@]}" --profile '*' ps --format '{{.Label "elastdocker.addon"}}')"; }

check_names() { # <add-ons>
  local available unknown
  available=$("${compose[@]}" config --profiles | sort)
  unknown=$(comm -23 <(as_lines "$1") <(echo "$available"))
  [ -z "$unknown" ] || {
    echo "There is no add-on named:" "$unknown" >&2
    echo "Name one or more of:" "$available" >&2
    return 1
  }
}

check_addons() { # <add-ons>: they exist, and have what they need
  check_names "$1"
  if grep -qx tailscale <<<"$1" && [ -z "${TS_AUTHKEY:-}" ]; then
    echo "The tailscale add-on needs an auth key. Create one at https://login.tailscale.com/admin/settings/keys" >&2
    echo "and set TS_AUTHKEY in .env." >&2
    return 1
  fi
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
