# Build environment for Anthropic's OSS Scanner:
# https://red.anthropic.com/oss-scanner/
#
# The scanner builds this with the repository as the context, then works in
# /src without network access, so everything the specs need is installed here.
#
#   bundle exec rspec                    # native IDNA (libidn through idn-ruby)
#   IDNA_MODE=pure bundle exec rspec     # pure-Ruby IDNA
FROM ruby:4.0-trixie

# The development and coverage groups aren't needed to run the specs.
ENV LANG=C.UTF-8 \
    BUNDLE_WITHOUT=development:coverage

# idn-ruby builds against libidn (IDNA2003), not the libidn2 in the base image
RUN apt-get update \
    && apt-get install -y --no-install-recommends libidn-dev \
    && rm -rf /var/lib/apt/lists/*

COPY . /src
WORKDIR /src

RUN bundle install

# Fail the build if either IDNA backend can't be loaded.
RUN bundle exec ruby -Ilib -e 'require "addressable/idna"; Addressable::IDNA.const_defined?(:UTF8_REGEX) and abort "native IDNA backend not loaded"' \
    && IDNA_MODE=pure bundle exec ruby -Ilib -e 'require "addressable/idna"; Addressable::IDNA.const_defined?(:UTF8_REGEX) or abort "pure IDNA backend not loaded"'

# Show that the image works, without failing the build on a failing spec.
RUN bundle exec rspec || echo "WARNING: specs failed with native IDNA"
RUN IDNA_MODE=pure bundle exec rspec || echo "WARNING: specs failed with pure IDNA"
