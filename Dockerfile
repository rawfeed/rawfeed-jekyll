# Pin the base image to a Debian release. For reproducible builds, also pin the image digest.
FROM ruby:3.4-slim-bookworm

LABEL description="rawfeed-jekyll - A batteries-included Jekyll framework and CLI"
LABEL maintainer="William C. Canin <hello.williamcanin@gmail.com>"

RUN apt-get update -qq && \
  apt-get install -y --no-install-recommends \
  build-essential \
  git \
  imagemagick \
  libffi-dev \
  nodejs \
  webp \
  && apt-get clean \
  && rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*

# Run as a normal user (uid 1000, the usual first user on Linux), not as root, so files written
# into the mounted project belong to you on the host.
RUN groupadd --gid 1000 rawfeed && \
  useradd --uid 1000 --gid 1000 --create-home rawfeed

ENV RAWFEED_DEV_PATH=/srv/jekyll \
  BUNDLE_PATH=/home/rawfeed/bundle \
  JEKYLL_ENV=development

WORKDIR /srv/jekyll
USER rawfeed

COPY --chown=rawfeed:rawfeed Gemfile Gemfile.lock rawfeed.gemspec ./
COPY --chown=rawfeed:rawfeed lib/ lib/
COPY --chown=rawfeed:rawfeed exe/ exe/

RUN bundle install --jobs "$(nproc)" --retry 3

COPY --chown=rawfeed:rawfeed . .

EXPOSE 4000 35729

CMD ["bundle", "exec", "rawfeed", "serve", "--host", "0.0.0.0", "--livereload"]
