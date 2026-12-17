#!/bin/sh
# Reproduces upstream's goreleaser build of the dunglas/mercure:v1.1.8 image
# (linux/amd64) from this checkout: same Go toolchain (go1.27.4), same tags,
# same ldflags, CGO off, then upstream's Dockerfile on the digest-pinned base.
#
# Usage: abdling/build.sh [image-tag]   (default abdling/mercure:v1.1.8-abdling.1)
# The tree must be clean and committed: the revision label is HEAD.
set -eu

REPO="$(cd "$(dirname "$0")/.." && pwd)"
TAG="${1:-abdling/mercure:v1.1.8-abdling.1}"
VERSION="1.1.8-abdling.1"
CACHE="${GO_CACHE_ROOT:-/tmp/mercure-abdling-go}"
DIST="$REPO/abdling/dist"
GOIMAGE="golang:1.27.4-alpine3.24@sha256:70bd7ddea8b6cbe5d6943cde279d6b67feb10cc924fb9100d1d8757c1575b280"
TAGS="deprecated_transport,deprecated_topic,deprecated_claim,nobadger,nomysql,nopgx"
LDFLAGS="-X 'github.com/caddyserver/caddy/v2/modules/caddyhttp.ServerHeader=Mercure.rocks Caddy' -X 'github.com/caddyserver/caddy/v2.CustomVersion=Mercure.rocks $VERSION Caddy' -X 'github.com/caddyserver/caddy/v2.CustomBinaryName=mercure'"

if [ -n "$(git -C "$REPO" status --porcelain --untracked-files=no)" ]; then
	echo "refusing to build: tracked files are modified (commit first)" >&2
	exit 1
fi
REVISION="$(git -C "$REPO" rev-parse HEAD)"

rm -rf "$DIST"
mkdir -p "$DIST/linux/amd64" "$CACHE/gocache" "$CACHE/gomodcache"

gorun() {
	docker run --rm \
		--user "$(id -u):$(id -g)" \
		-e HOME=/tmp \
		-e GOCACHE=/cache/gocache \
		-e GOMODCACHE=/cache/gomodcache \
		-e GOTOOLCHAIN=local \
		-e GOFLAGS=-mod=readonly \
		-e CGO_ENABLED=0 \
		-e GOOS=linux \
		-e GOARCH=amd64 \
		-v "$REPO:/src" \
		-v "$CACHE:/cache" \
		"$GOIMAGE" "$@"
}

# The binary (goreleaser: dir caddy/mercure, no -trimpath). git is not in the
# image, so VCS stamping is off; the revision is carried by the image label.
gorun sh -c "cd /src/caddy/mercure && go build -buildvcs=false -tags '$TAGS' -ldflags \"$LDFLAGS\" -o /src/abdling/dist/linux/amd64/mercure ."

# THIRD_PARTY_LICENSES.md, generated exactly as goreleaser's before-hook does.
gorun sh /src/third-party-licenses.sh /src/abdling/dist/THIRD_PARTY_LICENSES.md

cp "$REPO/Caddyfile" "$REPO/COPYRIGHT" "$REPO/LICENSE" "$REPO/NOTICE" "$DIST/"

docker build \
	--platform linux/amd64 \
	--build-arg TARGETPLATFORM=linux/amd64 \
	--label org.opencontainers.image.version="$VERSION" \
	--label org.opencontainers.image.revision="$REVISION" \
	--label org.opencontainers.image.created="$(git -C "$REPO" log -1 --format=%cI HEAD)" \
	--label org.opencontainers.image.source=https://github.com/dunglas/mercure \
	-f "$REPO/abdling/Dockerfile" \
	-t "$TAG" \
	"$DIST"

docker image inspect "$TAG" --format 'built {{index .RepoTags 0}} id={{.Id}}'
