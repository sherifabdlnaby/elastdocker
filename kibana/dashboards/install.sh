#!/bin/bash
# Creates each dashboard of this folder in Kibana. A dashboard that is there stays as it is, with your changes.
set -euo pipefail
cd "$(dirname "$0")"

kibana() { # <method> <dashboard> [curl options]
  curl -s --max-time 30 --cacert /certs/ca.crt -u "elastic:$ELASTIC_PASSWORD" -H 'kbn-xsrf: true' \
    -H 'elastic-api-version: 2023-10-31' -H 'Content-Type: application/json' \
    -X "$1" "https://kibana:5601/api/dashboards/$2" "${@:3}"
}

for file in *.json; do
  id=${file%.json}
  if [ "$(kibana GET "$id" -o /dev/null -w '%{http_code}')" = 200 ]; then continue; fi
  echo "Creating the dashboard $id"
  kibana PUT "$id" --fail-with-body -o /dev/null -d "@$file"
done
