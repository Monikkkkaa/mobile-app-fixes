# ── Stage 1: Build Flutter web ────────────────────────────────────────────────
FROM ubuntu:24.04 AS builder

ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && apt-get install -y --no-install-recommends \
    curl git unzip xz-utils zip libglu1-mesa ca-certificates \
    && rm -rf /var/lib/apt/lists/*

# Pin Flutter version to match pubspec.yaml sdk constraint (^3.11.5 → Flutter 3.44.x)
ARG FLUTTER_VERSION=3.44.1
RUN git clone --depth 1 --branch ${FLUTTER_VERSION} \
    https://github.com/flutter/flutter.git /opt/flutter

ENV PATH="/opt/flutter/bin:/opt/flutter/bin/cache/dart-sdk/bin:${PATH}"
RUN flutter precache --web --no-android --no-ios

WORKDIR /app

# Resolve dependencies before copying source for better layer caching
COPY pubspec.yaml pubspec.lock ./
RUN flutter pub get

# Inject env variables as the bundled .env asset
ARG API_BASE_URL
RUN echo "API_BASE_URL=${API_BASE_URL}" > .env

COPY . .

RUN flutter build web --release --no-tree-shake-icons

# ── Stage 2: Serve with Caddy ─────────────────────────────────────────────────
FROM caddy:2-alpine AS runner

COPY --from=builder /app/build/web /srv
COPY Caddyfile /etc/caddy/Caddyfile

EXPOSE 8080

HEALTHCHECK --interval=30s --timeout=5s --start-period=10s --retries=3 \
    CMD wget -qO- http://localhost:8080/health || exit 1
