#!/usr/bin/env bash
# Sends a log, a metric and a trace like an app does, and waits until Elasticsearch has them.
# shellcheck disable=SC1091,SC2154
. "$(dirname "$0")/lib.sh"

id=verify-$(date +%s)-$RANDOM
now=$(date +%s)000000000
later=$(($(date +%s) + 1))000000000
trace=$(printf '%016x%016x' "$(date +%s)" $((RANDOM + 1)))
span=$(printf '%016x' $((RANDOM + 1)))
resource='"resource":{"attributes":[{"key":"service.name","value":{"stringValue":"elk-verify"}},{"key":"verify.id","value":{"stringValue":"'$id'"}}]}'
collector=http://localhost:$(port collector 4318)

send() { # <signal> <body>
  curl -sS --fail-with-body --max-time 10 -o /dev/null "$collector/v1/$1" -H 'Content-Type: application/json' -d "$2"
}

arrives() { # <what> <index> <query>
  for _ in $(seq 60); do
    if [[ $(elasticsearch "/$2/_count?ignore_unavailable=true" -d "{\"query\":$3}") =~ \"count\":[1-9] ]]; then
      echo "✓ $1"
      return
    fi
    sleep 1
  done
  echo "✗ $1: nothing in $2 after 60 seconds. Read the logs with: mise run elk:logs collector monitor" >&2
  failed=true
}

send logs '{"resourceLogs":[{'"$resource"',"scopeLogs":[{"logRecords":[{"timeUnixNano":"'"$now"'","severityText":"INFO","body":{"stringValue":"Hello from elk:verify"}}]}]}]}'
send metrics '{"resourceMetrics":[{'"$resource"',"scopeMetrics":[{"metrics":[{"name":"verify.runs","gauge":{"dataPoints":[{"timeUnixNano":"'"$now"'","asInt":"1"}]}}]}]}]}'
send traces '{"resourceSpans":[{'"$resource"',"scopeSpans":[{"spans":[{"traceId":"'"$trace"'","spanId":"'"$span"'","name":"GET /verify","kind":2,"startTimeUnixNano":"'"$now"'","endTimeUnixNano":"'$later'"}]}]}]}'

failed=false
mine='{"term":{"resource.attributes.verify.id":"'$id'"}}'
recent='{"range":{"@timestamp":{"gte":"now-1m"}}}'
arrives "A log arrives" 'logs-*' "$mine"
arrives "A metric arrives" 'metrics-*' "$mine"
arrives "A trace arrives" 'traces-*' "$mine"
for service in es kibana logstash; do
  arrives "Stack Monitoring has recent data ($service)" ".monitoring-$service-8-mb" "$recent"
done
for log in elasticsearch.server kibana.log logstash.log; do
  arrives "The monitor has the logs of the stack ($log)" "logs-$log-default" '{"range":{"@timestamp":{"gte":"now-1h"}}}'
done
! $failed
