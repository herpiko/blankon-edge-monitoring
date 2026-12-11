#!/bin/bash
# Build blankon-edge-monitoring-offline_*_amd64.deb into ./build, inside a
# BlankOn container. The bundle the build fetches (offline/fetch-bundle.sh)
# is kept in build/offline-bundle and reused; --refresh fetches it again.
# Usage: ./build.sh [--refresh] [IMAGE]
set -euo pipefail
HERE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
REFRESH=0
[ "${1:-}" = --refresh ] && { REFRESH=1; shift; }
IMAGE=${1:-ghcr.io/blankon/blankon-nightly:latest}
mkdir -p "$HERE/build"
[ "$REFRESH" -eq 1 ] && rm -rf "$HERE/build/offline-bundle"
podman run --rm -v "$HERE:/work/blankon-edge-monitoring" -w /work/blankon-edge-monitoring "$IMAGE" bash -euc '
	apt-get update -qq >/dev/null
	DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends \
		debhelper shellcheck apt-utils ca-certificates curl git nodejs perl >/dev/null
	shellcheck -S warning -e SC1090 src/blankon-edge-monitoring-setup offline/fetch-bundle.sh
	if [ ! -f build/offline-bundle/VERSIONS ]; then
		rm -rf build/offline-bundle
		bash offline/fetch-bundle.sh build/offline-bundle
	fi
	ln -sfn build/offline-bundle offline-bundle
	trap "rm -f offline-bundle; dh_clean" EXIT
	dpkg-buildpackage -d -us -uc -b
	cp ../blankon-edge-monitoring-offline_*.deb build/'
ls -l "$HERE"/build/blankon-edge-monitoring-offline_*.deb
cat "$HERE/build/offline-bundle/VERSIONS"
