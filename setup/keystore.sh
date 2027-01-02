#!/bin/bash
# Adds secure settings to the Elasticsearch keystore. Every variable in .env is available here.
# Edit this file, then run `mise run elk` and `mise run elk:restart elasticsearch`.
set -e

echo "$ELASTIC_PASSWORD" | elasticsearch-keystore add -x 'bootstrap.password'

# Example: credentials for S3 snapshots
#echo "$AWS_ACCESS_KEY_ID" | elasticsearch-keystore add -x 's3.client.default.access_key'
#echo "$AWS_SECRET_ACCESS_KEY" | elasticsearch-keystore add -x 's3.client.default.secret_key'
