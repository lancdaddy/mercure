# abdling: upstream's ./Dockerfile at v1.1.8, unchanged except that (1) the base is
# pinned by digest to the exact caddy:2-alpine build upstream's dunglas/mercure:v1.1.8
# image was layered on (caddy v2.11.9 on alpine 3.24.4, built 2026-11-05; its five
# layer diff-ids match the stock image's first five) and (2) the
# `# syntax=docker/dockerfile:1` line is dropped: it pulls an unpinned, rolling
# BuildKit frontend at build time, and this file needs nothing beyond the built-in one.
# Build with abdling/build.sh.
FROM caddy:2.11.9-alpine@sha256:003a97808e781aa9f7e75cc2f43d34d461099031faf5e20faefb9f61126836f0

ARG TARGETPLATFORM

LABEL org.opencontainers.image.title=Mercure.rocks
LABEL org.opencontainers.image.description="Real-time made easy"
LABEL org.opencontainers.image.url=https://mercure.rocks
LABEL org.opencontainers.image.documentation=https://mercure.rocks/docs/hub/install
LABEL org.opencontainers.image.source=https://github.com/dunglas/mercure
LABEL org.opencontainers.image.licenses=AGPL-3.0-only
LABEL org.opencontainers.image.vendor="Kévin Dunglas"

COPY ${TARGETPLATFORM}/mercure /usr/bin/caddy
COPY Caddyfile /etc/caddy/Caddyfile
COPY COPYRIGHT LICENSE NOTICE THIRD_PARTY_LICENSES.md /usr/share/licenses/mercure/

# Transport-aware readiness check on the Caddy admin API (localhost:2019 by default).
HEALTHCHECK --interval=30s --timeout=5s --start-period=60s --retries=5 \
	CMD ["wget", "-q", "--spider", "http://127.0.0.1:2019/mercure/health/ready"]
