#!/bin/bash
# Builds Mosslight's own labwc: the stock compositor plus window animations (anim.c, anim-effects.c)
# and a retry for frames the screen refused. Needs git, meson and ninja.
# After an Arch update of labwc, run this again (mosslight-update does). If there is no patch for the new
# version, the newest one here is used; if it cannot build, the stock labwc still works.
set -e
here=$(dirname "$(realpath "$0")"); out="$here/../native/labwc"
ver=${1:-$(ls "$here"/labwc-*.patch | sed 's/.*labwc-\(.*\)\.patch/\1/' | sort -V | tail -1)}
work=$(mktemp -d "${TMPDIR:-/tmp}/mosslight-labwc.XXXXXX"); trap 'rm -rf -- "$work"' EXIT
"$here/../install/fetch.sh" https://github.com/labwc/labwc "$ver" "$work/src"
cd "$work/src"; cp "$here"/*.c src/; cp "$here"/anim*.h include/; git apply "$here/labwc-$ver.patch"
meson setup build --buildtype=release -Dman-pages=disabled -Dnls=disabled > /dev/null
ninja -C build labwc; strip build/labwc
./build/labwc --version; install -m755 build/labwc "$out"; echo "Built $(realpath "$out"). It is used from your next login."
