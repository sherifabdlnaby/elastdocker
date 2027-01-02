#!/usr/bin/env bash
# Shares Kibana and the collector with the tailnet, over HTTPS with a trusted certificate.
# shellcheck disable=SC1091,SC2154
. "$(dirname "$0")/lib.sh"

if [ "$1" = true ]; then
  tailscale serve --https=443 off
  tailscale serve --https=4318 off
  echo "Your tailnet can't reach Kibana and the collector through this machine's name anymore."
  exit
fi

kibana=https+insecure://localhost:$(port kibana 5601)
collector=http://localhost:$(port collector 4318)
taken=$(tailscale serve status --json | jq -r --arg kibana "$kibana" --arg collector "$collector" '
  .Web // {} | to_entries[]
  | (.key | split(":") | last) as $port
  | {"443": $kibana, "4318": $collector}[$port] as $ours
  | select($ours and .value.Handlers["/"].Proxy != $ours) | $port' | head -1)
if [ -n "$taken" ]; then
  echo "Tailscale already serves something else on port $taken. To stop that: tailscale serve --https=$taken off" >&2
  exit 1
fi

tailscale serve --bg --https=443 "$kibana"
tailscale serve --bg --https=4318 "$collector"
name=$(tailscale status --json | jq -r '.Self.DNSName | rtrimstr(".")')
echo
echo "Kibana:    https://$name"
echo "Your apps: https://$name:4318"
echo "To stop:   mise run elk:tailscale --off"
