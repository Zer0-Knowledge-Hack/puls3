# Build from the project root with:
# docker build -f puls3_server/Dockerfile .

# Build stage
FROM dart:3.12.2 AS build

# Create a minimal workspace that preserves locked server dependency versions.
# `dart pub get` also resolves dev dependencies, and the server's SDK contract
# tests (#375) use puls3_client and puls3_sdk, so they are copied
# too. None reaches the runtime image: only the compiled bundle does.
WORKDIR /app
COPY pubspec.lock .
COPY puls3_domain puls3_domain
COPY puls3_client puls3_client
COPY puls3_sdk puls3_sdk
COPY puls3_server puls3_server
# The hooks block repeats the root pubspec.yaml (#472): without it the sqlite3
# build hook downloads libsqlite3 from GitHub and fails on an error response.
# scripts/tests/sqlite3-hook-define.test.sh checks that both files keep it.
RUN printf '%s\n' \
  'name: _' \
  'environment:' \
  '  sdk: ^3.12.2' \
  'hooks:' \
  '  user_defines:' \
  '    sqlite3:' \
  '      source: system' \
  'workspace:' \
  '  - puls3_domain' \
  '  - puls3_client' \
  '  - puls3_sdk' \
  '  - puls3_server' \
  > pubspec.yaml
RUN dart pub get

# Build the server bundle. Serverpod 4 dependencies use Dart build hooks, so
# `dart compile exe` cannot produce a complete runtime artifact anymore.
WORKDIR /app/puls3_server
RUN dart build cli --target bin/main.dart --output build/server

# Add a fallback for the copy of possibly missing directories.
RUN mkdir -p config web migrations

# Final stage
FROM alpine:latest
WORKDIR /app

# Image annotations (ADR-0015). CI passes the commit and the CalVer version
# (YYYY.M.D+<short_sha>); a local build without them is labelled `unknown`.
ARG GIT_SHA=unknown
ARG APP_VERSION=unknown
LABEL org.opencontainers.image.version="$APP_VERSION" \
      org.opencontainers.image.revision="$GIT_SHA" \
      org.opencontainers.image.source="https://github.com/Zer0-Knowledge-Hack/puls3"

# The version health.check reports. `unknown` reports the package version.
ENV PULS3_APP_VERSION=$APP_VERSION

# Environment variables
ENV runmode=production
ENV serverid=default
ENV logging=normal
ENV role=monolith

# Copy runtime dependencies
COPY --from=build /runtime/ /

# Copy the executable and native libraries emitted by Dart build hooks.
COPY --from=build /app/puls3_server/build/server/bundle/ server/

# Copy configuration files and resources
COPY --from=build /app/puls3_server/config/ config/
COPY --from=build /app/puls3_server/web/ web/
COPY --from=build /app/puls3_server/migrations/ migrations/

# This file is required to enable the endpoint log filter in Insights.
COPY --from=build /app/puls3_server/lib/src/generated/protocol.yaml lib/src/generated/protocol.yaml

# Expose ports
EXPOSE 8080
EXPOSE 8081
EXPOSE 8082

# Define the entrypoint command
ENTRYPOINT ./server/bin/main --mode=$runmode --server-id=$serverid --logging=$logging --role=$role
