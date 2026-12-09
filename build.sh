#!/bin/bash
# Build blankon-edge-monitoring_*.deb into ./build, inside a BlankOn container
# (no debhelper needed on the host). Usage: ./build.sh [IMAGE]
set -euo pipefail
HERE=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
IMAGE=${1:-ghcr.io/blankon/blankon-nightly:latest}
mkdir -p "$HERE/build"
podman run --rm -v "$HERE:/work/blankon-edge-monitoring" -w /work/blankon-edge-monitoring "$IMAGE" bash -euc '
	apt-get update -qq >/dev/null
	DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends debhelper shellcheck >/dev/null
	shellcheck -S warning -e SC1090 src/blankon-edge-monitoring-setup
	dpkg-buildpackage -d -us -uc -b
	cp ../blankon-edge-monitoring_*.deb build/
	dh_clean'
ls -l "$HERE"/build/*.deb
