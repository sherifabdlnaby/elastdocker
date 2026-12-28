ARG ELASTICSEARCH_EXPORTER_VERSION=1.11.0

# Rebuilt from source: the v1.11.0 binary has high CVEs in Go's standard library and the golang.org/x modules.
# TODO: use the upstream image directly when a release newer than v1.11.0 is out.
FROM golang:1.26.12-alpine AS build
ARG ELASTICSEARCH_EXPORTER_VERSION
WORKDIR /src
ADD https://github.com/prometheus-community/elasticsearch_exporter.git#v${ELASTICSEARCH_EXPORTER_VERSION} .
RUN go get golang.org/x/net@v0.65.0 golang.org/x/text@v0.45.0 golang.org/x/crypto@v0.62.0 \
  && CGO_ENABLED=0 go build -trimpath -o /elasticsearch_exporter \
    -ldflags "-s -X github.com/prometheus/common/version.Version=${ELASTICSEARCH_EXPORTER_VERSION}" .

# https://github.com/prometheus-community/elasticsearch_exporter
FROM quay.io/prometheuscommunity/elasticsearch-exporter:v${ELASTICSEARCH_EXPORTER_VERSION}
COPY --from=build /elasticsearch_exporter /bin/elasticsearch_exporter
