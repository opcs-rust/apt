#!/bin/sh
# Turn build/*.deb into a signed apt repository in docs/ (GitHub Pages).
# Usage: ./repository.sh <gpg-key-id>
set -eu
cd "$(dirname "$0")"
key=${1:?usage: ./repository.sh <gpg-key-id>}
out=${OUT:-docs}

engine=${CONTAINER_ENGINE:-}
if [ -z "$engine" ]; then
	if command -v podman >/dev/null 2>&1 && podman info >/dev/null 2>&1; then
		engine=podman
	else
		engine=docker
	fi
fi

rm -rf "$out/pool/main/o/opcs"
mkdir -p "$out/pool/main/o/opcs"
cp build/*.deb "$out/pool/main/o/opcs/"
# shellcheck disable=SC2086 # optional flags may contain multiple words
"$engine" run --rm ${CONTAINER_FLAGS:-${DOCKER_FLAGS:-}} -v "$PWD/$out:/repo" -w /repo docker.io/library/debian:stable-slim sh -euc '
	apt-get update -qq && apt-get install -qq -y apt-utils >/dev/null
	for arch in amd64 arm64; do
		dir=dists/stable/main/binary-$arch
		mkdir -p $dir
		apt-ftparchive --arch $arch packages pool >$dir/Packages
		gzip -9nkf $dir/Packages
	done
	rm -f dists/stable/Release dists/stable/InRelease dists/stable/Release.gpg
	apt-ftparchive \
		-o APT::FTPArchive::Release::Origin=opcs-rust \
		-o APT::FTPArchive::Release::Label=opcs-rust \
		-o APT::FTPArchive::Release::Suite=stable \
		-o APT::FTPArchive::Release::Codename=stable \
		-o APT::FTPArchive::Release::Components=main \
		-o "APT::FTPArchive::Release::Architectures=amd64 arm64" \
		release dists/stable >/tmp/Release
	cp /tmp/Release dists/stable/Release
'
gpg --batch --pinentry-mode error --local-user "$key" --yes --clearsign -o "$out/dists/stable/InRelease" "$out/dists/stable/Release"
gpg --batch --pinentry-mode error --local-user "$key" --yes --armor --detach-sign -o "$out/dists/stable/Release.gpg" "$out/dists/stable/Release"
gpg --batch --yes --export -o "$out/opcs-archive-keyring.gpg" "$key"
touch "$out/.nojekyll"
