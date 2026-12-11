# Build environment for mkxp-z Android: works the same on Windows, macOS
# and Linux (Docker Desktop / Podman). The Android SDK packages (NDK,
# platform, build tools) are installed at build time from deps.json into a
# volume, so this image does not need rebuilding when versions change.
FROM ubuntu:24.04

ARG JDK_VERSION=21
ARG HOST_RUBY=3.1.6
ARG CMDLINE_TOOLS=13114758

ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8 \
    ANDROID_HOME=/opt/android-sdk \
    ANDROID_SDK_ROOT=/opt/android-sdk \
    GRADLE_USER_HOME=/opt/gradle-home \
    PATH=/opt/ruby/bin:/opt/cmdline-tools/bin:$PATH

RUN apt-get update && apt-get install -y --no-install-recommends \
      build-essential cmake autoconf automake libtool pkg-config bison xxd \
      wget curl git unzip zip python3 ca-certificates \
      openjdk-${JDK_VERSION}-jdk-headless \
      libssl-dev libyaml-dev zlib1g-dev libffi-dev libreadline-dev \
    && rm -rf /var/lib/apt/lists/*

# Host Ruby (same minor version as the Ruby we cross-compile).
# Download to ruby-build's cache with resume/retries: cache.ruby-lang.org can
# occasionally drop large downloads on slow connections.
RUN git clone --depth 1 https://github.com/rbenv/ruby-build /tmp/ruby-build \
    && mkdir -p /tmp/ruby-cache \
    && for attempt in 1 2 3 4 5 6; do \
         curl -fL -C - --connect-timeout 20 --speed-time 60 --speed-limit 1024 \
           https://cache.ruby-lang.org/pub/ruby/3.1/ruby-${HOST_RUBY}.tar.gz \
           -o /tmp/ruby-cache/ruby-${HOST_RUBY}.tar.gz && break; \
         sleep 5; \
       done \
    && tar -tzf /tmp/ruby-cache/ruby-${HOST_RUBY}.tar.gz > /dev/null \
    && RUBY_BUILD_CACHE_PATH=/tmp/ruby-cache /tmp/ruby-build/bin/ruby-build ${HOST_RUBY} /opt/ruby \
    && rm -rf /tmp/ruby-build /tmp/ruby-cache

# Android command line tools (sdkmanager), with resumable downloads.
RUN for attempt in 1 2 3 4 5 6; do \
      curl -fL -C - --connect-timeout 20 --speed-time 60 --speed-limit 1024 \
        https://dl.google.com/android/repository/commandlinetools-linux-${CMDLINE_TOOLS}_latest.zip \
        -o /tmp/clt.zip && break; \
      sleep 5; \
    done \
    && unzip -tq /tmp/clt.zip > /dev/null \
    && unzip -q /tmp/clt.zip -d /opt \
    && rm /tmp/clt.zip

# git refuses to work in a bind-mounted repo owned by another user
RUN git config --system --add safe.directory '*'

WORKDIR /src
