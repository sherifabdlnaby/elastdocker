#!/usr/bin/env bash
# Adds add-ons to COMPOSE_PROFILES in .env, or takes them out, and makes the stack match. With no name, it lists them.
#   scripts/addons.sh <compose command> add|remove [add-on...]
# shellcheck disable=SC1091,SC2154
compose_command=$1
. "$(dirname "$0")/lib.sh"
action=$1
shift

saved=$(as_lines "${COMPOSE_PROFILES:-}")
running=$(running_addons)

if [ $# = 0 ]; then
  "${compose[@]}" --profile '*' config --format json |
    jq -r '[.services[].labels | select(."elastdocker.about") | "\(."elastdocker.addon")\t\(."elastdocker.about")"] | unique[]' |
    while IFS=$'\t' read -r name about; do
      state=
      if grep -qx "$name" <<<"$running"; then state="running"; fi
      if grep -qx "$name" <<<"$saved"; then state="✅ on"; fi
      printf '%-11s %-8s %s\n' "$name" "$state" "$about"
    done
  exit
fi

named=$(as_lines "$@")
if [ "$action" = add ]; then
  addons=$(as_lines "$saved" "$named")
  check_addons "$addons"
else
  check_names "$named"
  if grep -qx nodes <<<"$named"; then
    echo "Can't remove nodes: the cluster keeps data on them, and does not start without them." >&2
    echo "To go back to one node, delete all data with mise run elk:prune, then take nodes out of COMPOSE_PROFILES in .env." >&2
    exit 1
  fi
  addons=$(comm -23 <(echo "$saved") <(echo "$named"))
fi

if [ "$addons" != "$saved" ]; then
  [ -f .env ] || cp .env.example .env
  cp -p .env .env.new # keeps the permissions
  awk -v line="COMPOSE_PROFILES=$(paste -sd, - <<<"$addons")" '
    /^COMPOSE_PROFILES=/ { if (!done) print line; done = 1; next }
    { print }
    END { if (!done) print line }' .env >.env.new
  mv .env.new .env
fi
COMPOSE_PROFILES=$(paste -sd, - <<<"$addons")
export COMPOSE_PROFILES

if [ "$action" = remove ]; then
  read -ra services <<<"$("${compose[@]}" --profile '*' ps --all --format '{{.Label "elastdocker.addon"}} {{.Service}}' |
    while read -r name service; do if grep -qx "$name" <<<"$named"; then printf '%s ' "$service"; fi; done)"
  # Without a name, rm removes the containers of every service.
  if [ ${#services[@]} != 0 ]; then "${compose[@]}" --profile '*' rm --stop --force "${services[@]}"; fi
  # A stack that is down stays down.
  [ -n "$("${compose[@]}" ps --quiet elasticsearch)" ] || exit 0
fi
exec scripts/start.sh "$compose_command"
