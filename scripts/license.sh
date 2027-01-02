#!/usr/bin/env bash
# Shows the license, or switches to the named one.
# shellcheck disable=SC1091,SC2154
. "$(dirname "$0")/lib.sh"

if [ -n "${1:-}" ]; then
  answer=$(elasticsearch "/_license/start_$1?acknowledge=true" -X POST)
  if [[ $answer != *"_was_started\":true"* ]]; then
    echo "Elasticsearch did not switch to the $1 license: $(jq -r '.error_message // .error.reason // .' <<<"$answer")" >&2
    exit 1
  fi
fi

elasticsearch '/_license' | jq -r '.license | "License: \(.type), \(.status)\(if .expiry_date then ", until \(.expiry_date[:10])" else "" end)"'
