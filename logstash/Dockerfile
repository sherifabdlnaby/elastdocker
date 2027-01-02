ARG ELK_VERSION

# https://github.com/elastic/logstash-docker
FROM docker.elastic.co/logstash/logstash:${ELK_VERSION}

# Install the OS security fixes Elastic's image does not ship yet (UBI packages).
USER 0
RUN microdnf upgrade -y --refresh --nodocs --setopt=install_weak_deps=0 && microdnf clean all
USER 1000

HEALTHCHECK --interval=10s --timeout=10s --retries=12 --start-period=3m --start-interval=3s \
  CMD ["sh", "-c", "curl -sf http://127.0.0.1:9600/_health_report | grep -vq '\"status\":\"red\"'"]

# Add your logstash plugins setup here
# Example: RUN logstash-plugin install logstash-filter-json
