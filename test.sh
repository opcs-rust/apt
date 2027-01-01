#!/bin/sh
# Sign a repository with a throwaway key, then `apt install opcs` from it.
set -eu
cd "$(dirname "$0")"
version=$(sed -n 's/^version=//p' build.sh)

engine=${CONTAINER_ENGINE:-}
if [ -z "$engine" ]; then
	if command -v podman >/dev/null 2>&1 && podman info >/dev/null 2>&1; then
		engine=podman
	else
		engine=docker
	fi
fi

GNUPGHOME=$(mktemp -d "${TMPDIR:-/tmp}/opcs-apt-test.XXXXXX")
export GNUPGHOME
trap 'gpgconf --kill all; rm -rf "$GNUPGHOME" build/test-repo' EXIT
gpg --batch --quiet --passphrase '' --quick-generate-key 'opcs apt test' ed25519 sign 1d
rm -rf build/test-repo
OUT=build/test-repo CONTAINER_ENGINE="$engine" ./repository.sh 'opcs apt test'

for image in debian:oldstable-slim debian:stable-slim ubuntu:24.04; do
	for arch in amd64 arm64; do
		# shellcheck disable=SC2086 # optional flags may contain multiple words
		"$engine" run --rm ${CONTAINER_FLAGS:-${DOCKER_FLAGS:-}} --platform "linux/$arch" -v "$PWD/build/test-repo:/repo:ro" \
			-e VERSION="$version" \
			"docker.io/library/$image" sh -euc '
			echo "deb [signed-by=/repo/opcs-archive-keyring.gpg] file:/repo stable main" \
				>/etc/apt/sources.list.d/opcs.list
			apt-get update -qq
			apt install -y -qq opcs >/dev/null 2>&1
			test "$(opcs --version)" = "opcs $VERSION"
			opcs parse H22.9 | grep -q "Lower Digestive Tract"
			status=0
			opcs check Z94.2 M10.4 >/dev/null || status=$?
			test "$status" = 1
			test "$(opcs fake --count 2 | wc -l)" -eq 2
		'
		echo "ok $image $arch"
	done
done
