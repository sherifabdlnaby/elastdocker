#!/usr/bin/env bash
# Checks the config files without starting the stack. Needs no Docker engine.
set -euo pipefail
cd "$(dirname "$0")/.."

docker compose --profile '*' config --quiet

same() { # <what> <list> <list>
  if [ "$(sort <<<"$2")" != "$(sort <<<"$3")" ]; then
    echo "✗ $1" >&2
    diff <(sort <<<"$2") <(sort <<<"$3") >&2
    return 1
  fi
  echo "✓ $1"
}

same "docker-compose.yml has one default version" \
  "$(grep -o 'ELK_VERSION:-[0-9.]*' docker-compose.yml | sort -u | wc -l | tr -d ' ')" 1
same ".env.example shows the defaults of docker-compose.yml" \
  "$(sed -n '/^#ELK_BIND_ADDR=$/d; s/^#\([A-Z_0-9]*\)=\(.*\)/${\1:-\2}/p' .env.example)" \
  "$(sed -n 's/^#\([A-Z_0-9]*\)=\(.*\)/${\1:-\2}/p' .env.example | while read -r setting; do grep -oF -m1 "$setting" docker-compose.yml | head -1; done)"
same "mise run elk knows every add-on" \
  "$(docker compose config --profiles)" \
  "$(mise tasks info elk --json | jq -r '.usage_spec.cmd.args[0].choices.choices[]')"
same "recipes.env.example has every recipe" \
  "$(basename -s .yml collector/recipes/*.yml)" \
  "$(sed -n 's/^# \([a-z]*\)$/\1/p' recipes.env.example)"
