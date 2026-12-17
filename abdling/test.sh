#!/bin/sh
# Runs upstream's CI test steps (minus -race / go-deadlock, which need cgo) in
# the pinned Go toolchain upstream used to build v1.1.8 (go1.27.4).
# Usage: abdling/test.sh <log-dir>   (run from anywhere; mounts the repo at /src)
set -eu

REPO="$(cd "$(dirname "$0")/.." && pwd)"
LOGDIR="${1:-$REPO/abdling/test-logs}"
CACHE="${GO_CACHE_ROOT:-/tmp/mercure-abdling-go}"
GOIMAGE="golang:1.27.4-alpine3.24@sha256:70bd7ddea8b6cbe5d6943cde279d6b67feb10cc924fb9100d1d8757c1575b280"
FULL_TAGS="deprecated_transport,deprecated_topic,deprecated_claim,nobadger,nomysql,nopgx"
REDUCED_TAGS="deprecated_transport,nobadger,nomysql,nopgx"

mkdir -p "$LOGDIR" "$CACHE/gocache" "$CACHE/gomodcache"

run() {
	name="$1"
	workdir="$2"
	tags="$3"
	shift 3
	echo "== $name"
	set +e
	docker run --rm \
		--user "$(id -u):$(id -g)" \
		-e HOME=/tmp \
		-e GOCACHE=/cache/gocache \
		-e GOMODCACHE=/cache/gomodcache \
		-e GOTOOLCHAIN=local \
		-e GOFLAGS=-mod=readonly \
		-v "$REPO:/src" \
		-v "$CACHE:/cache" \
		-w "$workdir" \
		"$GOIMAGE" \
		go test -count=1 -tags="$tags" "$@" ./... >"$LOGDIR/$name.log" 2>&1
	status=$?
	set -e
	echo "exit=$status" >>"$LOGDIR/$name.log"
	tail -n 3 "$LOGDIR/$name.log"
}

run root-full-tags /src "$FULL_TAGS"
run root-reduced-tags /src "$REDUCED_TAGS"
run caddy-full-tags /src/caddy "$FULL_TAGS" -timeout 5m
