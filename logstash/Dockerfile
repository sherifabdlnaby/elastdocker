ARG ELK_VERSION

# ADD downloads the gems because JRuby's own HTTPS downloads can hang.
FROM scratch AS gems
ADD --chmod=644 --checksum=sha256:75bdfeaa17e4af168fae2c262867b2992087aef39d8580965cb90d37a7d093c2 https://rubygems.org/gems/mustache-1.1.3.gem /
ADD --chmod=644 --checksum=sha256:5a8ea634d0a65727a972742fac4ffac690faceb0dad255ae39745807ed9e6e41 https://rubygems.org/gems/nokogiri-1.19.8-java.gem /
ADD --chmod=644 --checksum=sha256:8bd5ab4281cf8a094e709ef64d26da6f488a7dc45508958c9c20097dcbe21781 https://rubygems.org/gems/pleaserun-0.0.35.gem /
ADD --chmod=644 --checksum=sha256:8235c1d08f0c461bedcff4413bbeba888173e5b09e1332ae951c98f0ee460dcc https://rubygems.org/gems/rack-3.2.9.gem /
ADD --chmod=644 --checksum=sha256:e5087dd0f4604ae37a55b09b6f9fdc88b276e7c8fe057137591693da5639bf90 https://rubygems.org/gems/rubyzip-3.9.0.gem /

# https://github.com/elastic/logstash-docker
FROM docker.elastic.co/logstash/logstash:${ELK_VERSION}

# Install the OS security fixes Elastic's image does not ship yet (UBI packages).
# Bump OS_PACKAGE_UPGRADE_TRIGGER in every Dockerfile to get newer fixes past Docker's build cache.
ARG OS_PACKAGE_UPGRADE_TRIGGER="1"
USER 0
RUN : "${OS_PACKAGE_UPGRADE_TRIGGER}" && microdnf upgrade -y --refresh --nodocs --setopt=install_weak_deps=0 && microdnf clean all
USER 1000

# Install security fixes for the bundled gems. Bundler keeps a newer version that the base image already has.
# The development gems leave the Gemfile: the image does not ship them, and an offline update stops on a missing gem.
RUN --mount=type=bind,from=gems,target=/gems \
  export BUNDLE_GEMFILE="$PWD/Gemfile" BUNDLE_PATH="$PWD/vendor/bundle" BUNDLE_WITHOUT=development \
  && sed -i '/:group => :development/d' Gemfile \
  && GEM_HOME="$(echo vendor/bundle/jruby/*)" bin/ruby -S gem install --local --ignore-dependencies --no-document /gems/*.gem \
  && bin/ruby -S bundle update --local --conservative mustache nokogiri pleaserun rack rubyzip \
  && bin/ruby -S bundle clean \
  && rm -rf .bundle vendor/bundle/jruby/*/cache

HEALTHCHECK --interval=240s --timeout=120s --retries=5 \
  CMD ["curl", "-s", "-XGET", "http://127.0.0.1:9600"]

# Add your logstash plugins setup here
# Example: RUN logstash-plugin install logstash-filter-json
