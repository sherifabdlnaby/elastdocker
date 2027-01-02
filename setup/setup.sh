#!/bin/bash
# Creates what is missing in ./secrets. Every start runs it.
# setup.sh [certificates] [keystore] [credentials]: creates the named parts again.
set -euo pipefail

SECRETS=/secrets
CERTS=$SECRETS/certs
CREDENTIALS=$SECRETS/credentials
NODE=$SECRETS/elasticsearch
CONFIG=/usr/share/elasticsearch/config
FORCED=" $* "
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

# A file that another container reads appears complete or not at all.
save() { # <source> <target>
  mkdir -p "$(dirname "$2")"
  cp "$1" "$2.tmp"
  mv "$2.tmp" "$2"
}

forced() { [[ $FORCED == *" $1 "* ]]; }

random() { head -c 256 /dev/urandom | tr -dc A-Za-z0-9 | head -c 32; }

certificates() {
  if ! forced certificates && [ -f $CERTS/ca/ca.crt ]; then
    [ -d $CERTS/fleet-server ] && [ -f $CERTS/fleet-server/fleet-server.crt ] ||
      echo "These certificates have no entry for the fleet add-on. To use it, create them again with: mise run elk:setup"
    return
  fi
  echo "Creating the TLS certificates..."
  elasticsearch-certutil ca --silent --pem --out "$WORK/ca.zip"
  (cd "$WORK" && unzip -qq ca.zip)
  elasticsearch-certutil cert --silent --pem --ca-cert "$WORK/ca/ca.crt" --ca-key "$WORK/ca/ca.key" \
    --in /setup/instances.yml --out "$WORK/certs.zip"
  (cd "$WORK" && unzip -qq certs.zip)
  for folder in "$WORK"/*/; do
    name=$(basename "$folder")
    [ "$name" = ca ] && continue
    # Clients that know only the fingerprint of the CA need the CA in the chain.
    cat "$WORK/ca/ca.crt" >>"$WORK/$name/$name.crt"
    save "$WORK/$name/$name.crt" $CERTS/"$name"/"$name".crt
    save "$WORK/$name/$name.key" $CERTS/"$name"/"$name".key
  done
  save "$WORK/ca/ca.key" $SECRETS/ca/ca.key
  save "$WORK/ca/ca.crt" $CERTS/ca/ca.crt
}

keystore() {
  local inputs
  inputs=$({
    cat /setup/keystore.sh
    env | grep -vE '^(HOSTNAME|PWD|SHLVL|_)=' | sort
  } | sha256sum | cut -d ' ' -f 1)
  if ! forced keystore && [ -f $NODE/elasticsearch.keystore ] && [ "$(cat $NODE/.keystore-inputs 2>/dev/null)" = "$inputs" ]; then
    return
  fi
  echo "Creating the Elasticsearch keystore..."
  rm -f $CONFIG/elasticsearch.keystore
  elasticsearch-keystore create --silent
  bash /setup/keystore.sh
  save $CONFIG/elasticsearch.keystore $NODE/elasticsearch.keystore
  echo "$inputs" >$NODE/.keystore-inputs
}

credentials() {
  if ! forced credentials && [ -f $NODE/users_roles ]; then return; fi
  echo "Creating one login per service..."
  rm -f $CONFIG/users $CONFIG/users_roles $CONFIG/service_tokens
  touch $CONFIG/users $CONFIG/users_roles

  local name roles password
  while read -r name roles; do
    password=$(random)
    elasticsearch-users useradd "$name" -p "$password" -r "$roles"
    mkdir -p $CREDENTIALS/"$name"
    printf %s "$name" >$CREDENTIALS/"$name"/username
    printf %s "$password" >$CREDENTIALS/"$name"/password
    printf '%s:%s' "$name" "$password" | base64 -w 0 >$CREDENTIALS/"$name"/basic
  done <<'USERS'
collector telemetry_writer
monitor remote_monitoring_collector,remote_monitoring_agent,telemetry_writer,snapshot_monitor
logstash logstash_pipeline
apm-server apm_server
USERS

  local token
  for name in kibana fleet-server; do
    token=$(elasticsearch-service-tokens create elastic/$name elastdocker | sed 's/.* = //')
    mkdir -p $CREDENTIALS/$name
    printf %s "$token" >$CREDENTIALS/$name/token
  done

  save $CONFIG/service_tokens $NODE/service_tokens
  save $CONFIG/users $NODE/users
  save $CONFIG/users_roles $NODE/users_roles
}

kibana_config() {
  cat >"$WORK/kibana.yml" <<YAML
elasticsearch.serviceAccountToken: "$(cat $CREDENTIALS/kibana/token)"
xpack.fleet.outputs:
  - id: fleet-default-output
    name: Elasticsearch
    type: elasticsearch
    is_default: true
    is_default_monitoring: true
    hosts: ["\${FLEET_ELASTICSEARCH_URL}"]
    ca_trusted_fingerprint: "$(grep -v CERTIFICATE $CERTS/ca/ca.crt | base64 -d | sha256sum | cut -d ' ' -f 1)"
YAML
  save "$WORK/kibana.yml" $CREDENTIALS/kibana/kibana.yml
}

# Every container reads these files as user 1000. Only the certificate of the authority is public.
permissions() {
  chown -R 1000:0 $CERTS $CREDENTIALS $NODE
  chmod -R u=rwX,g=rX,o= $CERTS $CREDENTIALS $NODE
  chmod 755 $CERTS $CERTS/ca
  chmod 644 $CERTS/ca/ca.crt
  if [ -d $SECRETS/ca ]; then chmod 700 $SECRETS/ca; fi
  # Docker gives a new volume to root when its folder is not in the image.
  chown 1000:0 /volumes/*
}

certificates
keystore
credentials
kibana_config
permissions
echo "Setup is complete."
