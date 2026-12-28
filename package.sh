#!/bin/sh
# Runs inside the Rust Alpine container: compile, then assemble the .deb.
set -eu
umask 022
apk add --no-cache dpkg >/dev/null
mkdir /src
tar xzf /apt/build/source.tar.gz -C /src --strip-components=1
cd /src
# Link Alpine's patched musl-dev rather than Rust's bundled self-contained musl 1.2.5.
self_contained="$(rustc --print target-libdir)/self-contained"
for object in libc.a crt1.o Scrt1.o rcrt1.o crti.o crtn.o; do
	cp "/usr/lib/$object" "$self_contained/$object"
done
# The published crate does not carry the workspace's release profile.
CARGO_PROFILE_RELEASE_OVERFLOW_CHECKS=true RUSTFLAGS="-C target-feature=+crt-static" cargo build --release --locked

root=/tmp/root
install -Dm755 target/release/opcs "$root/usr/bin/opcs"
install -Dm644 /apt/LICENSE.md "$root/usr/share/doc/opcs/copyright"
mkdir "$root/DEBIAN"
cat >"$root/DEBIAN/control" <<EOF
Package: opcs
Version: $VERSION
Architecture: $ARCH
Maintainer: Joel Parker Henderson <joel@joelparkerhenderson.com>
Installed-Size: $(du -ks "$root/usr" | cut -f1)
Section: utils
Priority: optional
Homepage: https://opcs-rust.github.io/
Description: command line for OPCS-4 procedure codes
 Parse and check OPCS-4 codes, list chapters and standards, query your own
 release file, and generate synthetic episodes. It is statically linked and
 ships no classification content.
 .
 Independent work, not affiliated with or endorsed by NHS England.
EOF
dpkg-deb --root-owner-group -Zxz --build "$root" "/apt/build/opcs_${VERSION}_$ARCH.deb"
