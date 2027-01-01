#!/bin/sh
# Build opcs_<version>_<arch>.deb for amd64 and arm64 from the published crate.
set -eu
cd "$(dirname "$0")"
version=0.6.2
revision=1
sha256=7b5529c9e7d92ce69de7b039089fc7e1ea8871a9e1cc203f1df14444dce50fb0
image=docker.io/library/rust:1.100-alpine

engine=${CONTAINER_ENGINE:-}
if [ -z "$engine" ]; then
	if command -v podman >/dev/null 2>&1 && podman info >/dev/null 2>&1; then
		engine=podman
	else
		engine=docker
	fi
fi

mkdir -p build
rm -f build/*.deb
curl -sSfL -o build/source.tar.gz \
	"https://static.crates.io/crates/opcs-cli/opcs-cli-$version.crate"
echo "$sha256  build/source.tar.gz" | shasum -a 256 -c -

for arch in ${ARCHES:-amd64 arm64}; do
	# shellcheck disable=SC2086 # optional flags may contain multiple words
	"$engine" run --rm ${CONTAINER_FLAGS:-${DOCKER_FLAGS:-}} --platform "linux/$arch" -v "$PWD:/apt" \
		-e VERSION="$version-$revision" -e ARCH="$arch" \
		"$image" /apt/package.sh
done
