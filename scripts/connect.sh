#!/usr/bin/env bash
# Prints the environment that connects an app to the collector. The hints go to stderr, so eval works.
# shellcheck disable=SC1091,SC2154
. "$(dirname "$0")/lib.sh"

endpoint=http://localhost:$(port collector 4318)

case $1 in
claude-code)
  echo "# Run this, then start Claude Code: eval \"\$(mise run elk:connect claude-code)\"" >&2
  echo "export CLAUDE_CODE_ENABLE_TELEMETRY=1"
  echo "export OTEL_METRICS_EXPORTER=otlp"
  echo "export OTEL_LOGS_EXPORTER=otlp"
  ;;
otel)
  echo "# For a container on the network '$("${compose[@]}" config --format json | jq -r .networks.default.name)', the endpoint is http://collector:4318" >&2
  echo "export OTEL_SERVICE_NAME=my-app"
  ;;
esac
echo "export OTEL_EXPORTER_OTLP_PROTOCOL=http/protobuf"
echo "export OTEL_EXPORTER_OTLP_ENDPOINT=$endpoint"
