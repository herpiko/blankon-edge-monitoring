#!/bin/bash
# Build blankon-edge-monitoring-offline_*_amd64.deb into ./build, inside a
# BlankOn container: fetch the bundle (offline/fetch-bundle.sh) into
# build/offline-bundle, then package it with debian-offline/ as debian/.
# The bundle is kept between builds; --refresh fetches it again.
# Usage: ./build-offline.sh [--refresh] [IMAGE]
set -euo pipefail
HERE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
REFRESH=0
[ "${1:-}" = --refresh ] && { REFRESH=1; shift; }
IMAGE=${1:-ghcr.io/blankon/blankon-nightly:latest}
mkdir -p "$HERE/build"
[ "$REFRESH" -eq 1 ] && rm -rf "$HERE/build/offline-bundle"
podman run --rm -v "$HERE:/work/blankon-edge-monitoring" -w /work/blankon-edge-monitoring "$IMAGE" bash -euc '
	apt-get update -qq >/dev/null
	DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends debhelper shellcheck >/dev/null
	shellcheck -S warning -e SC1090 src/blankon-edge-monitoring-setup offline/fetch-bundle.sh
	if [ ! -f build/offline-bundle/VERSIONS ]; then
		bash offline/fetch-bundle.sh build/offline-bundle.new
		rm -rf build/offline-bundle
		mv build/offline-bundle.new build/offline-bundle
	fi
	# A copy of the source with debian-offline/ as its debian/.
	src=/tmp/blankon-edge-monitoring-offline
	rm -rf "$src"
	mkdir -p "$src"
	cp -a src "$src/"
	cp -a debian-offline "$src/debian"
	ln -s "$PWD/build/offline-bundle" "$src/offline-bundle"
	(cd "$src" && dpkg-buildpackage -d -us -uc -b)
	cp /tmp/blankon-edge-monitoring-offline_*.deb build/'
ls -l "$HERE"/build/blankon-edge-monitoring-offline_*.deb
cat "$HERE/build/offline-bundle/VERSIONS"
