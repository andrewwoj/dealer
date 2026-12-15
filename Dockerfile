FROM ruby:2.4.2

# Debian Jessie is EOL; switch apt sources to archive.debian.org (jessie/updates lacks arm64)
# and install Node.js 8 LTS from nodejs.org since Debian Jessie has no arm64 nodejs package.
RUN printf 'deb http://archive.debian.org/debian jessie main\n' > /etc/apt/sources.list \
  && echo 'Acquire::Check-Valid-Until "false";' > /etc/apt/apt.conf.d/99no-check-valid-until \
  && apt-get update -qq \
  && apt-get install -y --no-install-recommends --force-yes \
    build-essential \
    libpq-dev \
    imagemagick \
    postgresql-client \
    shared-mime-info \
  && rm -rf /var/lib/apt/lists/* \
  && case "$(dpkg --print-architecture)" in \
    amd64) NODE_ARCH="x64" ;; \
    arm64) NODE_ARCH="arm64" ;; \
    armhf) NODE_ARCH="armv7l" ;; \
    armel) NODE_ARCH="armv6l" ;; \
    i386) NODE_ARCH="x86" ;; \
    ppc64el) NODE_ARCH="ppc64le" ;; \
    s390x) NODE_ARCH="s390x" ;; \
    *) echo "Unsupported architecture: $(dpkg --print-architecture)" >&2; exit 1 ;; \
  esac \
  && curl -fsSL "https://nodejs.org/dist/v8.17.0/node-v8.17.0-linux-${NODE_ARCH}.tar.xz" \
    | tar -xJf - -C /usr/local --strip-components=1

WORKDIR /app

COPY Gemfile Gemfile.lock ./
RUN bundle install --jobs 4 --retry 3

COPY . .

RUN chmod +x /app/bin/docker-entrypoint

EXPOSE 3000

ENTRYPOINT ["/app/bin/docker-entrypoint"]
CMD ["bundle", "exec", "puma", "-C", "config/puma.rb"]
