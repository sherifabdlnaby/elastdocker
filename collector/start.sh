#!/bin/bash
# Starts a collector with the named config files, and adds what .env and recipes.env turn on.
set -euo pipefail
cd /config

recipes=${RECIPES:-}
configs=()
for config in health.yml "$@"; do configs+=(--config "$config"); done

for recipe in ${recipes//,/ }; do
  if [ ! -f "recipes/$recipe.yml" ]; then
    echo "There is no recipe named '$recipe'. Set RECIPES in recipes.env to one or more of:" recipes/*.yml >&2
    exit 1
  fi
  configs+=(--config "recipes/$recipe.yml")
done

if [ -n "${FORWARD_OTLP_ENDPOINT:-}" ]; then
  # The collector reads a YAML map. OTEL_EXPORTER_OTLP_HEADERS has the form name=value,name=value.
  headers=
  IFS=, read -ra pairs <<<"${FORWARD_OTLP_HEADERS:-}"
  for pair in "${pairs[@]}"; do headers+="\"${pair%%=*}\": \"${pair#*=}\", "; done
  export FORWARD_OTLP_HEADERS="{$headers}"
  configs+=(--config forward.yml)
fi

if [[ ",${ADDONS:-}," == *,apm-server,* ]]; then
  configs+=(--config monitor-apm-server.yml)
fi

exec elastic-agent otel "${configs[@]}"
