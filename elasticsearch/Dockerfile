ARG ELK_VERSION

# https://github.com/elastic/elasticsearch-docker
FROM docker.elastic.co/elasticsearch/elasticsearch:${ELK_VERSION}

# Install the OS security fixes Elastic's image does not ship yet (UBI packages).
USER 0
RUN microdnf upgrade -y --refresh --nodocs --setopt=install_weak_deps=0 && microdnf clean all

# setup/setup.sh creates these files in ./secrets/elasticsearch, mounted at config/setup.
RUN for f in elasticsearch.keystore service_tokens users users_roles; do ln -sf "setup/$f" "config/$f"; done
USER 1000:0

# Add healthcheck
WORKDIR /usr/share/elasticsearch
COPY scripts/docker-healthcheck .
HEALTHCHECK --interval=10s --timeout=10s --retries=12 --start-period=3m --start-interval=2s CMD ["sh", "./docker-healthcheck"]

# Add your elasticsearch plugins setup here
# Example: RUN elasticsearch-plugin install analysis-icu
#RUN elasticsearch-plugin install --batch repository-s3
