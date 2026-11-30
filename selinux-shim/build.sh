#!/bin/sh
# Build the shim with the Android clang that build.sh already downloads.
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
CLANG=${CLANG:-$HERE/../workdir/downloads/linux-x86/clang-r416183b/bin/clang}
OUT=$HERE/../overlay/system/usr/share/vince-halium/odm
mkdir -p "$OUT/lib64" "$OUT/lib"
build() { # $1 = target triple, $2 = output dir
	"$CLANG" --target="$1" -fuse-ld=lld -shared -fPIC -O2 -nostdlib \
		-fvisibility=hidden -Wall -Werror \
		-Wl,--version-script="$HERE/libselinux.map" \
		-Wl,--hash-style=both -Wl,-z,noexecstack -Wl,--build-id \
		-Wl,-soname,libsestatus_shim.so \
		-o "$2/libsestatus_shim.so" "$HERE/sestatus_shim.c"
}
build aarch64-linux-android31 "$OUT/lib64"
build armv7a-linux-androideabi31 "$OUT/lib"
