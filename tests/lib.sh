# shellcheck shell=bash
# shellcheck disable=SC2154,SC2120
# Sourced by stack.sh: one isolated stack per scenario, and the checks.

export COMPOSE_PROJECT_NAME=elktest ELK_NETWORK_NAME=elktest ELK_BIND_ADDR=127.0.0.1
export ELK_PORT=29200 ELK_TRANSPORT_PORT=29300 ELK_KIBANA_PORT=25601 ELK_BEATS_PORT=25044 ELK_LOGSTASH_PORT=29600
export ELK_OTLP_PORT=24318 ELK_OTLP_GRPC_PORT=24317 ELK_DEMO_PORT=28090 ELK_FLEET_PORT=28220 ELK_APM_PORT=28200 ELK_EXPORTER_PORT=29114
stack_settings=$(env | grep -E '^(ELK_|COMPOSE_PROJECT_NAME)')

run() { # <scenario>
  echo "━━ $1"
  work=$(mktemp -d)
  mkdir -p "$work/stack" "$work/v5"
  (cd "$repo" && git ls-files -z --cached --others --exclude-standard | while IFS= read -r -d '' f; do [ -e "$f" ] && printf '%s\0' "$f"; done | tar -c --null -T -) | tar -x -C "$work/stack"
  export MISE_TRUSTED_CONFIG_PATHS=$work
  (
    cd "$work/stack"
    echo "$stack_settings" >.env
    trap 'finish $?' EXIT
    set -e
    "test_$1"
    check "no data is outside of a data stream" only_data_streams
    no_deprecations
  )
}

finish() { # <exit code>
  if [ "$1" != 0 ]; then
    echo "━━ failed, in $PWD"
    docker compose --profile '*' ps --all
    docker compose --profile '*' logs --tail 200
  fi
  [ -n "${KEEP:-}" ] && return
  servers recipes down --volumes --remove-orphans >/dev/null 2>&1
  docker rm "$COMPOSE_PROJECT_NAME-app" >/dev/null 2>&1 || true
  docker compose --project-name elktest-box --profile '*' down --volumes >/dev/null 2>&1
  docker compose --profile '*' down --volumes --remove-orphans >/dev/null 2>&1
  docker network rm "$ELK_NETWORK_NAME" >/dev/null 2>&1 || true
}

# A network that other containers made, like the one of an app.
join_network() {
  docker network create "$ELK_NETWORK_NAME" >/dev/null
  echo "ELK_NETWORK_EXTERNAL=true" >>.env
}

servers() { # <file> <compose arguments>: other containers than the stack, so in another project
  docker compose --project-name elktest-servers --file "tests/$1.compose.yml" "${@:2}"
}

start() { mise run elk "$@"; }

check() { # <what> <command...>
  local what=$1
  shift
  if "$@"; then
    echo "✓ $what"
  else
    echo "✗ $what" >&2
    return 1
  fi
}

eventually() { # TRIES=<n>: two seconds apart
  for _ in $(seq "${TRIES:-90}"); do
    "$@" >/dev/null 2>&1 && return
    sleep 2
  done
  "$@"
}

fails() { ! "$@"; }
holds() { [[ $1 == *"$2"* ]] || { echo "got: ${1:0:500}" && return 1; }; }

elasticsearch() { # <path> [curl options]
  curl -sS --max-time 30 --cacert secrets/certs/ca/ca.crt -u "elastic:${ELASTIC_PASSWORD:-changeme}" \
    -H 'Content-Type: application/json' "https://localhost:$ELK_PORT$1" "${@:2}"
}
elasticsearch_answers() { elasticsearch '/_cluster/health' | grep -E 'green|yellow' >/dev/null; }

kibana() { # <path> [curl options]
  curl -sS --fail-with-body --max-time 30 --cacert secrets/certs/ca/ca.crt -u "elastic:${ELASTIC_PASSWORD:-changeme}" \
    -H 'kbn-xsrf: true' -H 'x-elastic-internal-origin: test' "https://localhost:$ELK_KIBANA_PORT$1" "${@:2}"
}

count() { # <index> <query>
  elasticsearch "/$1/_count?ignore_unavailable=true" -d "{\"query\":$2}" | jq -e '.count'
}
since() { echo "{\"range\":{\"@timestamp\":{\"gte\":\"$1\",\"format\":\"epoch_second\"}}}"; }
has() { [ "$(count "$1" "$2")" -gt 0 ]; }
absent() { [ "$(count "$1" "$2")" = 0 ]; }

# Kibana does not find logs, metrics and traces that are in a plain index.
only_data_streams() {
  elasticsearch '/_resolve/index/logs-*,metrics-*,traces-*,.monitoring-*?expand_wildcards=all' |
    jq -e '[.indices[] | select(.data_stream == null) | .name] | if . == [] then true else (., false) end'
}

failed_orders() {
  echo '{"bool":{"filter":[{"term":{"resource.attributes.service.name":"demo-payments"}},{"term":{"status.code":"Error"}}]}}'
}

dashboard() { kibana "/api/dashboards/$1" -H 'elastic-api-version: 2023-10-31'; }
package() { kibana "/api/fleet/epm/packages/$1" | jq -e '.item.status == "installed"'; }
fleet_is_online() { kibana /api/fleet/agents | jq -e '.items | length == 1 and .[0].status == "online"'; }
exporter_reads_everything() {
  local metrics
  metrics=$(curl -sf "http://localhost:$ELK_EXPORTER_PORT/metrics" | grep '^elasticsearch_scrape_success')
  [[ $metrics == *' 1'* && $metrics != *' 0'* ]] || { echo "$metrics" && return 1; }
}
three_green_nodes() { elasticsearch '/_cluster/health' | jq -e '.status == "green" and .number_of_nodes == 3'; }
forwarded() { servers forward logs backend | grep -F "$1" >/dev/null; }

service() { # a service on the Applications screen
  local range
  range=$(jq -rn '"start=\(now - 900 | todate | sub("Z"; ".000Z"))&end=\(now | todate | sub("Z"; ".000Z"))"')
  kibana "/internal/apm/services?$range&environment=ENVIRONMENT_ALL&kuery=&probability=1&documentType=serviceTransactionMetric&rollupInterval=1m&useDurationSummary=true" |
    jq -e --arg name "$1" 'any(.items[]; .serviceName == $name)'
}

same_containers() { # <command...>
  local before after
  before=$(docker compose --profile '*' ps --format '{{.ID}} {{.Service}}' | sort)
  "$@"
  after=$(docker compose --profile '*' ps --format '{{.ID}} {{.Service}}' | sort)
  [ "$before" = "$after" ] || {
    diff <(echo "$before") <(echo "$after"); return 1
  }
}

# Code and origin of the deprecated calls that Elastic's own code makes, with no setting to avoid them.
elastic_calls='
  _application/analytics beats
  _application/analytics kibana
  TransportLocalClusterStateAction-local-parameter beats
  default_metric null
  dot-prefix null
  open_system_index_access observability
'

no_deprecations() {
  # First, because the next check makes a deprecated call itself: it reads the system indices.
  check "no deprecated call" no_deprecated_calls
  check "no deprecated Elasticsearch setting" no_elasticsearch_deprecations
  check "no deprecated Kibana setting" no_kibana_deprecations
  check "no deprecation in the logs of Logstash and the collectors" no_deprecations_in_logs
}
no_elasticsearch_deprecations() {
  elasticsearch /_migration/deprecations | jq -e 'if all(.[]; length == 0) then true else (., false) end'
}
no_kibana_deprecations() {
  kibana /api/deprecations/ | jq -e 'if .deprecations == [] then true else (., false) end'
}
no_deprecated_calls() {
  local calls unknown
  calls=$(elasticsearch '/.logs-elasticsearch.deprecation-default/_search?size=1000&ignore_unavailable=true' |
    jq -r '.hits.hits[]._source | "\(."event.code") \(."elasticsearch.elastic_product_origin") \(.message)"')
  unknown=$(while read -r code origin message; do
    [ -z "$code" ] || grep -qxF "  $code $origin" <<<"$elastic_calls" || echo "$code $origin $message"
  done <<<"$calls" | sort -u)
  [ -z "$unknown" ] || { echo "$unknown" && return 1; }
}
no_deprecations_in_logs() {
  local found
  found=$(docker compose --profile '*' logs --no-log-prefix logstash collector monitor docker demo-shop demo-payments 2>/dev/null |
    grep -iE "deprecated|deprecation" | sort -u || true)
  [ -z "$found" ] || { echo "$found" | cut -c1-400 && return 1; }
}
