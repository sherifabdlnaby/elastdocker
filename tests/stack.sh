#!/usr/bin/env bash
# Starts the stack from a fresh copy of this repo, with its own name, ports and data, and checks one scenario.
#   tests/stack.sh <scenario>...      with no scenario, it lists them
#   KEEP=1                            leaves the stack of the last scenario running
# shellcheck disable=SC1091,SC2154
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd)
source "$repo/tests/lib.sh"

test_core() {
  start
  mise run elk:verify
  check "the license is a trial" holds "$(mise run elk:license)" 'trial, active'
  check "Kibana has the Claude Code dashboard" eventually dashboard claude-code
  check "a second start changes nothing" same_containers start
  check "an unknown add-on stops the start" fails mise run elk nope

  docker compose stop elasticsearch
  curl -sf -o /dev/null "http://localhost:$ELK_OTLP_PORT/v1/logs" -H 'Content-Type: application/json' \
    -d '{"resourceLogs":[{"resource":{"attributes":[{"key":"service.name","value":{"stringValue":"sent-while-down"}}]},"scopeLogs":[{"logRecords":[{"body":{"stringValue":"x"}}]}]}]}'
  sleep 15
  docker compose start elasticsearch
  check "data that arrives while Elasticsearch is down is not lost" eventually \
    has 'logs-*' '{"term":{"resource.attributes.service.name":"sent-while-down"}}'

  mise run elk:license basic
  check "the license is basic" holds "$(mise run elk:license)" 'basic, active'
  mise run elk:verify
}

# An expired trial blocks Kibana, so the stack switches to the free license by itself.
test_expired-trial() {
  start
  check "the license is a trial" holds "$(mise run elk:license)" 'trial, active'
  docker compose down
  check "the stack starts 35 days later" \
    docker compose --file docker-compose.yml --file tests/expired-trial.compose.yml up --detach --build --wait
  check "the license is basic" holds "$(mise run elk:license)" 'basic, active'
}

# No mise: the README promises that Docker alone is enough.
test_basic() {
  echo "ELK_LICENSE=basic" >>.env
  docker compose up --detach --wait
  check "the license is basic" holds "$(mise run elk:license)" 'basic, active'
  mise run elk:verify
  docker compose --profile prometheus up --detach --wait
  check "the exporter reads everything it asks for" eventually exporter_reads_everything
}

test_docker() {
  start docker demo
  check "the logs name their container and machine" eventually has 'logs-docker-default' \
    "{\"bool\":{\"filter\":[{\"term\":{\"container.name\":\"$COMPOSE_PROJECT_NAME-demo-shop-1\"}},{\"term\":{\"host.name\":\"$(docker info --format '{{.Name}}')\"}}]}}"
  check "the logs of the stack stay out of them" absent 'logs-docker-default' \
    "{\"terms\":{\"container.name\":[$(printf "\"$COMPOSE_PROJECT_NAME-%s-1\"," elasticsearch kibana logstash collector monitor)\"$COMPOSE_PROJECT_NAME-docker-1\"]}}"
  check "containers have metrics" eventually \
    has 'metrics-dockerstatsreceiver.otel-default' "{\"term\":{\"resource.attributes.container.name\":\"$COMPOSE_PROJECT_NAME-kibana-1\"}}"
  check "the machine has metrics" eventually has 'metrics-hostmetricsreceiver.otel-default' '{"match_all":{}}'
  check "Kibana installs the Docker dashboards" eventually package docker_otel

  docker compose stop collector
  check "the monitor works without the collector" eventually has '.monitoring-es-8-mb' "$(since "$(date +%s)")"
  docker run --name "$COMPOSE_PROJECT_NAME-app" alpine echo "logged-while-the-collector-is-down"
  sleep 15
  docker compose start collector
  check "logs of a container are not lost while the collector is down" eventually \
    has 'logs-docker-default' '{"match_phrase":{"message":"logged-while-the-collector-is-down"}}'
}

# Two machines that know only the address of the stack: one with the shipper of this repo, one with its own Filebeat.
test_boxes() {
  echo "ELK_OTLP_BIND_ADDR=0.0.0.0" >>.env
  sed -i.bak 's/^ELK_BIND_ADDR=.*/ELK_BIND_ADDR=0.0.0.0/' .env
  cp -R . "$work/box"
  start
  printf 'COMPOSE_PROJECT_NAME=%s\nELK_NETWORK_NAME=%s\n' elktest-box elktest-box >"$work/box/.env"
  echo 'services: {docker: {extra_hosts: [host.docker.internal:host-gateway]}}' >"$work/box/docker-compose.override.yml"
  (cd "$work/box" && mise run elk:ship "http://host.docker.internal:$ELK_OTLP_PORT")
  docker run --name "$COMPOSE_PROJECT_NAME-app" alpine echo "from-a-container-on-another-machine"
  check "the shipper of a machine sends its logs" eventually has 'logs-docker-default' "{\"term\":{\"container.name\":\"$COMPOSE_PROJECT_NAME-app\"}}"
  check "the shipper of a machine sends its metrics" eventually has 'metrics-hostmetricsreceiver.otel-default' '{"match_all":{}}'
  servers filebeat up --detach
  check "the Filebeat of a machine sends its logs through Logstash" eventually \
    has 'logs-generic-default' '{"match_phrase":{"message":"from-a-filebeat-on-another-machine"}}'
}

test_demo() {
  start demo
  check "Applications lists the shop" eventually service demo-shop
  check "Applications lists the payments" eventually service demo-payments
  check "a log of the shop links to its trace" eventually \
    has 'logs-*' '{"bool":{"filter":[{"term":{"resource.attributes.service.name":"demo-shop"}},{"exists":{"field":"trace_id"}}]}}'
  check "orders work" absent 'traces-*' "$(failed_orders)"
  curl -sf -o /dev/null -X POST "http://localhost:$ELK_DEMO_PORT/break"
  check "the switch breaks the payments" eventually has 'traces-*' "$(failed_orders)"
}

test_addons() {
  cp .env .env.before
  start docker
  check "an add-on that runs does not need .env" cmp .env .env.before
  check "an unknown add-on changes nothing" fails mise run elk:add demo nope
  check "an add-on without its key changes nothing" fails mise run elk:add tailscale
  check ".env is as it was" cmp .env .env.before

  chmod 600 .env
  mise run elk:add demo prometheus
  check ".env has the add-ons" grep -qx 'COMPOSE_PROFILES=demo,prometheus' .env
  check ".env has the rest too" grep -qxF "$(grep ^ELK_PORT .env.before)" .env
  check ".env keeps its permissions" holds "$(ls -l .env)" '-rw-------'
  check "the list shows what is on" holds "$(mise run elk:add | grep ^prometheus)" '✅ on'
  check "a second add changes nothing" same_containers mise run elk:add demo

  mise run elk:remove demo docker
  check ".env lost the add-on" grep -qx 'COMPOSE_PROFILES=prometheus' .env
  check "only the named add-ons stop" holds "$(docker compose --profile '*' ps --all --format '{{.Label "elastdocker.addon"}}' | sort -u | xargs)" prometheus
  check "a second remove changes nothing" same_containers mise run elk:remove demo
  check "nodes stay, for the data on them" fails mise run elk:remove nodes
  docker compose down
  mise run elk:remove prometheus
  check "a stack that is down stays down" holds "[$(docker compose ps --quiet)]" '[]'
  start
}

test_fleet() {
  start fleet
  check "its own logs arrive" eventually has 'logs-elastic_agent*' '{"match_all":{}}'
  # It reports an error of its first seconds until the next check-in, five minutes later.
  TRIES=240 check "the Fleet Server is online" eventually fleet_is_online
}

test_apm-server() {
  start apm-server
  local now
  now=$(date +%s)000000
  curl -sf --cacert secrets/certs/ca/ca.crt "https://localhost:$ELK_APM_PORT/intake/v2/events" \
    -H 'Authorization: Bearer secrettokengoeshere' -H 'Content-Type: application/x-ndjson' --data-binary @- <<JSON
{"metadata":{"service":{"name":"classic-app","agent":{"name":"nodejs","version":"4.0.0"}}}}
{"transaction":{"id":"945254c567a5417e","trace_id":"0123456789abcdef0123456789abcdef","type":"request","duration":32.5,"timestamp":$now,"span_count":{"started":0}}}
JSON
  check "a trace of an Elastic APM agent arrives" eventually has 'traces-apm*' '{"term":{"service.name":"classic-app"}}'
  check "Stack Monitoring has APM Server" eventually has '.monitoring-beats-8-mb' '{"term":{"beat.type":"apm-server"}}'
}

test_nodes() {
  start nodes
  check "three nodes make a green cluster" eventually three_green_nodes
  mise run elk:verify
}

test_recipes() {
  cp tests/recipes.env recipes.env
  join_network
  servers recipes up --detach --wait
  start
  # RabbitMQ has metrics only for its queues.
  docker compose exec -T collector curl -sf -u guest:guest -X PUT http://rabbitmq:15672/api/queues/%2F/orders -d '{"durable":true}'
  local receiver
  for receiver in postgresql mysql redis mongodb nginx rabbitmq kafkametrics prometheus; do
    check "metrics arrive from $receiver" eventually has "metrics-${receiver}receiver.otel-default" '{"match_all":{}}'
  done
  check "Kibana installs the PostgreSQL dashboards" eventually package postgresql_otel

  sed -i.bak 's/^RECIPES=.*/RECIPES=nope/' recipes.env
  check "an unknown recipe stops the start" fails mise run elk
  check "the collector names the recipes" holds "$(docker compose logs collector)" "no recipe named 'nope'"
}

test_forward() {
  join_network
  servers forward up --detach --wait
  {
    echo "FORWARD_OTLP_ENDPOINT=http://backend:8080"
    echo "FORWARD_OTLP_HEADERS=Authorization=Basic dGVzdA==,X-Scope=demo"
  } >>.env
  start
  mise run elk:verify
  local signal
  for signal in logs metrics traces; do
    check "the second backend gets the $signal" eventually \
      forwarded "/v1/$signal Basic dGVzdA== demo"
  done
}

# A v5 stack with its own password and data, then the files of this version on top, as `git pull` does.
test_upgrade() {
  git -C "$repo" archive v5.3.0 | tar -x -C "$work/v5"
  cd "$work/v5"
  sed -i.bak 's/^ELASTIC_PASSWORD=.*/ELASTIC_PASSWORD=changeme-v5/; /^COMPOSE_PROJECT_NAME=/d' .env
  cat "$work/stack/.env" >>.env
  docker compose -f docker-compose.setup.yml run --rm certs
  docker compose -f docker-compose.setup.yml run --rm keystore
  docker compose up --detach --build elasticsearch kibana
  export ELASTIC_PASSWORD=changeme-v5
  check "v5 runs" eventually elasticsearch_answers
  elasticsearch '/kept/_doc/1?refresh=true' -X PUT -d '{"from":"v5"}'
  local certificate
  certificate=$(cat secrets/certs/ca/ca.crt)

  # The deprecated calls of v5 do not count for v9.
  docker compose stop kibana
  elasticsearch /_data_stream/.logs-elasticsearch.deprecation-default -X DELETE

  cp -R "$work/stack/." "$work/v5/"
  echo "ELASTIC_PASSWORD=changeme-v5" >>.env
  start
  check "the data of v5 is there" eventually has kept '{"term":{"from.keyword":"v5"}}'
  check "the certificate authority is the same" holds "$(cat secrets/certs/ca/ca.crt)" "$certificate"
  mise run elk:verify
}

test_tailscale() {
  start
  mkdir bin
  cp tests/fake-tailscale bin/tailscale
  export PATH=$PWD/bin:$PATH TAILSCALE_LOG=$PWD/tailscale.log
  check "it prints the address" holds "$(mise run elk:tailscale)" 'https://box.example.ts.net'
  check "it shares Kibana" holds "$(cat "$TAILSCALE_LOG")" "serve --bg --https=443 https+insecure://localhost:$ELK_KIBANA_PORT"
  check "it shares the collector" holds "$(cat "$TAILSCALE_LOG")" "serve --bg --https=4318 http://localhost:$ELK_OTLP_PORT"
  check "it leaves a port that is taken" fails env TAILSCALE_TAKEN=1 mise run elk:tailscale
  check "the add-on asks for an auth key" holds "$(mise run elk tailscale 2>&1)" 'set TS_AUTHKEY in .env'
}

if [ $# = 0 ]; then declare -F | sed -n 's/^declare -f test_//p'; fi
for scenario in "$@"; do run "$scenario"; done
